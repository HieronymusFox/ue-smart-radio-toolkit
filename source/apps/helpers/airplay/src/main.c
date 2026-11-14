/*
 * main.c - a minimal AirPlay 1 (RAOP) receiver daemon for the UE Smart Radio.
 * Drives philippe44's libraop receiver engine (raop_server.c / raop_streamer.c, MIT): it advertises
 * _raop._tcp over libmdns, accepts an iPhone's RTSP session, decrypts and decodes ALAC, and serves the
 * audio as a local HTTP stream (PCM or WAV) that Standalone Radio's player can play. Crypto is mbedTLS
 * via our ssl_compat shim.
 *
 *   usage: uesr-airplay [name] [codec pcm|wav] [iface]
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdbool.h>
#include <signal.h>
#include <unistd.h>
#include <sys/time.h>
#include <arpa/inet.h>
#include <netinet/in.h>
#include <sys/socket.h>
#include <errno.h>
#include <pthread.h>

#include "cross_log.h"
#include "cross_net.h"
#include "mdnssvc.h"
#include "raop_server.h"

/* the log-level globals the libraop modules declare extern */
log_level util_loglevel = lINFO;
log_level raop_loglevel = lINFO;
log_level main_log = lINFO;
log_level *loglevel = &main_log;

static volatile int running = 1;
static void on_signal(int s) { (void) s; running = 0; }

/* The mDNS group after a Wi-Fi restart. A driver reload (/etc/init.d/wlan stop; start) makes a new eth1, and
   the multicast membership libmdns took at its start (224.0.0.251 on the old interface) goes with the old one: the
   kernel stops passing the phones' mDNS queries in, and the radio drops out of AirPlay lists until the receiver
   restarts.
   Every 5 s the main thread looks for the group on the interface (/proc/net/dev_mcast); when it is gone, a socket of
   our own joins it again on the LAN address. Linux 2.6.26 passes a group's packets to every socket bound to the port
   once the interface is in the group (ip_mc_sf_allow allows a socket with no entry for that interface), so libmdns's
   own socket hears the queries again. The socket is made new each time: closing the old one drops its stale entry. */
static int mc_sock = -1;
static int mc_failed = 0;

static int mdns_group_on(const char* iface) {
	FILE* f = fopen("/proc/net/dev_mcast", "r");
	if (!f) return 1;   /* cannot tell: leave it as it is */
	char line[192];
	int on = 0;
	while (fgets(line, sizeof(line), f)) {
		if (strstr(line, "01005e0000fb") && (!iface || strstr(line, iface))) { on = 1; break; }
	}
	fclose(f);
	return on;
}

static void mdns_group_join(struct in_addr host) {
	if (mc_sock >= 0) close(mc_sock);
	mc_sock = socket(AF_INET, SOCK_DGRAM, 0);
	if (mc_sock < 0) return;
	struct ip_mreq m;
	memset(&m, 0, sizeof(m));
	m.imr_multiaddr.s_addr = inet_addr("224.0.0.251");
	m.imr_interface = host;
	if (setsockopt(mc_sock, IPPROTO_IP, IP_ADD_MEMBERSHIP, &m, sizeof(m)) == 0) {
		printf("mDNS group 224.0.0.251 was gone from the interface (a Wi-Fi restart): joined again on %s\n", inet_ntoa(host));
		mc_failed = 0;
	} else if (!mc_failed) {
		/* the Wi-Fi is down or has no address yet: tried again every 5 s, told once */
		printf("mDNS group 224.0.0.251 gone from the interface; joining again failed (errno %d), trying every 5 s\n", errno);
		mc_failed = 1;
	}
	fflush(stdout);
}

static void read_mac(const char* iface, unsigned char mac[6]) {
	memset(mac, 0, 6);
	if (!iface) return;
	char path[128];
	snprintf(path, sizeof(path), "/sys/class/net/%s/address", iface);
	FILE* f = fopen(path, "r");
	if (!f) return;
	unsigned int b[6];
	if (fscanf(f, "%x:%x:%x:%x:%x:%x", &b[0], &b[1], &b[2], &b[3], &b[4], &b[5]) == 6)
		for (int i = 0; i < 6; i++) mac[i] = (unsigned char) b[i];
	fclose(f);
}

/* State the AirPlay applet watches to drive Standalone Radio's player. Written atomically.
   Format, one field per line: generation, state(playing|stopped), http-port, host, title, artist, album, volume
   (0 to 100 from the phone's AirPlay volume, -1 when the phone has sent none yet), cover (the address of the phone's
   cover for the current title, empty when none). The applet takes the title, artist, album and cover from here, not
   from the audio stream: through the stream the cover reached the screen only after 4.5-6 s, the stream itself
   costing 1-2 s of it, and Now Playing takes a cover only for the title it already has, so both go the same way.
   (The line count of this file is kept: the log lines carry their line numbers.) */
#define STATE_FILE "/tmp/airplay.state"
static int g_volume = -1;
static int g_gen = 0;
static unsigned g_port = 0;
static int g_playing = 0;
static char g_host[40] = "127.0.0.1";   /* the radio's own LAN IP; the HTTP stream binds to it, not loopback */
static char g_title[256] = "", g_artist[256] = "", g_album[256] = "";
static char g_cover[256] = "";
/* When the cover and the current title arrived, wall clock in ms (lines 10 and 11 of the state file). The
   SiriusXM app sends a new address for the same cover every 2-4 s, so a new address does not mean a new song: after a
   channel change the previous song's cover can be taken for the next song and the next song's own cover ignored. The
   applet takes a cover that came at most 1 s before the title or after it. */
static long long g_cover_ms = 0, g_title_ms = 0;
/* When the song ends, wall clock in ms (line 12; 0 when not known), from the phone's progress (start,
   current, end in 44100 Hz frames). The applet uses it to blank the art when the song has ended. */
static long long g_end_ms = 0;
static long long wall_ms(void) {
	struct timeval tv;
	gettimeofday(&tv, NULL);
	return (long long) tv.tv_sec * 1000 + tv.tv_usec / 1000;
}
/* The cover is shrunk on its own thread, after the phone has been answered. It is stamped with the
   time it ARRIVED (set by raop_server.c just before RAOP_ARTWORK), so the applet's rule, a cover counts for a title that came
   before it, sees the phone's own order and not the moment the shrink ended. */
long long uesr_wall_ms(void) { return wall_ms(); }
long long uesr_cover_arrival_ms = 0;

/* The phone's cover shrunk to 143 x 143 (the Small Art view) by Standalone Base's own converter and served as a
   PNG of a few KB instead of the phone's JPEG.
   Why: the phone's 180 KB JPEG took the screen 6.4 s to fetch; shrunk, 3-23 ms; the shrink itself takes
   0.65-1 s. Returns a malloc'ed PNG, or NULL to serve the JPEG (the converter failed). */
#include <sys/wait.h>
#include <sys/time.h>
#include <fcntl.h>
#define SHRINKER "/usr/share/jive/applets/StandaloneBase/svgpngrenderer"
uint8_t* uesr_small_cover(const uint8_t* jpeg, int len, int* out_len) {
	*out_len = 0;
	if (!jpeg || len <= 0) return NULL;
	/* The same cover again is not shrunk again. The SiriusXM
	   iPhone app sends the same JPEG every 3-4 s (nine 180,224-byte covers in 60 s), each
	   shrink taking 0.9-3.8 s of this one-core radio's processor. The last JPEG and its PNG are kept (about 220 KB);
	   bytes equal -> a copy of that PNG, no converter run. The caller serves it under a new address as before. */
	static uint8_t *last_jpeg = NULL, *last_png = NULL;
	static int last_jpeg_len = 0, last_png_len = 0;
	if (last_jpeg && last_png && len == last_jpeg_len && !memcmp(jpeg, last_jpeg, (size_t) len)) {
		uint8_t* again = malloc((size_t) last_png_len);
		if (again) {
			memcpy(again, last_png, (size_t) last_png_len);
			*out_len = last_png_len;
			LOG_INFO("small cover: the same %d byte JPEG again, its %d byte PNG reused", len, last_png_len);
			return again;
		}
	}
	struct timeval t0, t1;
	gettimeofday(&t0, NULL);
	FILE* f = fopen("/tmp/ap_cover_in.jpg", "wb");
	if (!f) return NULL;
	size_t w = fwrite(jpeg, 1, (size_t) len, f);
	fclose(f);
	if (w != (size_t) len) return NULL;
	unlink("/tmp/ap_cover_out.png");
	pid_t pid = fork();
	if (pid < 0) return NULL;
	if (pid == 0) {
		int null = open("/dev/null", O_WRONLY);
		if (null >= 0) { dup2(null, 1); dup2(null, 2); }
		execl(SHRINKER, SHRINKER, "--input", "/tmp/ap_cover_in.jpg", "--output", "/tmp/ap_cover_out.png",
		      "--width", "143", "--height", "143", (char*) NULL);
		_exit(127);
	}
	int status = 0;
	if (waitpid(pid, &status, 0) < 0 || !WIFEXITED(status) || WEXITSTATUS(status) != 0) {
		LOG_WARN("small cover: converter failed (status %d); the phone's JPEG is served", status);
		return NULL;
	}
	f = fopen("/tmp/ap_cover_out.png", "rb");
	if (!f) return NULL;
	fseek(f, 0, SEEK_END);
	long n = ftell(f);
	fseek(f, 0, SEEK_SET);
	uint8_t* out = (n > 0 && n < 1024 * 1024) ? malloc((size_t) n) : NULL;
	if (out && fread(out, 1, (size_t) n, f) != (size_t) n) { free(out); out = NULL; }
	fclose(f);
	gettimeofday(&t1, NULL);
	if (out) {
		*out_len = (int) n;
		LOG_INFO("small cover: %d byte JPEG -> %ld byte PNG in %ld ms", len, n,
		         (long) ((t1.tv_sec - t0.tv_sec) * 1000 + (t1.tv_usec - t0.tv_usec) / 1000));
		/* kept for the same cover's next arrival; on no memory nothing is kept and the next one is shrunk */
		free(last_jpeg); free(last_png);
		last_jpeg = malloc((size_t) len); last_png = malloc((size_t) n);
		if (last_jpeg && last_png) {
			memcpy(last_jpeg, jpeg, (size_t) len); memcpy(last_png, out, (size_t) n);
			last_jpeg_len = len; last_png_len = (int) n;
		} else {
			free(last_jpeg); free(last_png);
			last_jpeg = last_png = NULL; last_jpeg_len = last_png_len = 0;
		}
	}
	return out;
}

static void copy_field(char* dst, const char* src) {
	size_t n = 0;
	if (src) for (; src[n] && n < 255; n++) dst[n] = (src[n] == '\n' || src[n] == '\r') ? ' ' : src[n];
	dst[n] = 0;
}

static void write_state(void) {
	FILE* f = fopen(STATE_FILE ".tmp", "w");
	if (!f) return;
	fprintf(f, "%d\n%s\n%u\n%s\n%s\n%s\n%s\n%d\n%s\n%lld\n%lld\n%lld\n", g_gen, g_playing ? "playing" : "stopped",
	        g_port, g_host, g_title, g_artist, g_album, g_volume, g_cover, g_cover_ms, g_title_ms, g_end_ms);
	fclose(f);
	rename(STATE_FILE ".tmp", STATE_FILE);
}

/* The phone's fields as the stream will carry them. raop_server.c calls this callback before it copies the
   fields into the stream's title (raopst_metadata), whose format is "%s%s%s" of artist, (artist ? " - " :
   ""), title: it prints the artist and the title even when they are missing, and a missing one prints as
   "(null)". So neither may be missing: a missing artist or title is made empty. Making an empty
   artist missing, to drop the lone " - ", shows "(null)" before the title. The lone " - " an empty artist
   leaves is taken off by the AirPlay applet. */
static void tidy(raopsr_metadata_t* m) {
	if (!m) return;
	if (!m->artist) m->artist = strdup("");
	if (!m->title) m->title = strdup("");
}

/* The cover is cleared only at a stop (TEARDOWN): not at a new title, since the SiriusXM app sends the next song's
   cover just before its title (about 80 ms before), and not at PLAY, since a sender may send
   the cover before PLAY (pyatv sends the cover, then PLAY; clearing it there makes every
   picture come from the lookup). The applet tells a new cover from an earlier song's by its address. */
static void clear_titles(void) { g_title[0] = g_artist[0] = g_album[0] = 0; }

/* The callback runs on the RTSP thread and, for PLAY and the metadata after it, on
   the RTP thread. One lock over its body, so that the fields and the state file are never written by both at once. It is
   the innermost lock: nothing in the callback takes another. */
static pthread_mutex_t g_state_lock = PTHREAD_MUTEX_INITIALIZER;

/* the receiver's lifecycle callback (varargs per event, see raop_server.c) */
static void raop_cb(void* owner, raopsr_event_t event, ...) {
	(void) owner;
	va_list args;
	va_start(args, event);
	pthread_mutex_lock(&g_state_lock);
	switch (event) {
	case RAOP_STREAM: {
		unsigned port = va_arg(args, unsigned);
		g_port = port;
		LOG_INFO("event STREAM: audio HTTP stream on port %u", port);
		break;
	}
	case RAOP_PLAY: {
		unsigned port = va_arg(args, unsigned);
		/* a new play starts without the last play's titles: kept, they would show on a play from another app
		   that sends none */
		g_port = port; g_gen++; g_playing = 1; clear_titles();
		write_state();
		printf("PLAY http://127.0.0.1:%u/stream  (state -> playing)\n", port);
		fflush(stdout);
		LOG_INFO("event PLAY: http port %u", port);
		break;
	}
	case RAOP_FLUSH:  LOG_INFO("event FLUSH"); break;
	case RAOP_PAUSE:  LOG_INFO("event PAUSE"); break;
	case RAOP_STOP:
		g_playing = 0; clear_titles(); g_cover[0] = 0; g_end_ms = 0; write_state();
		LOG_INFO("event STOP");
		break;
	case RAOP_VOLUME: {
		double v = va_arg(args, double);
		/* the phone's slider, 0 (mute) to 1 (full), passed on for the applet to set as the radio's volume,
		   so that the volume control of the phone's AirPlay screen works on the radio; the receiver itself
		   does not change the level of the audio */
		int vol = (int) (v * 100.0 + 0.5);
		if (vol < 0) vol = 0;
		if (vol > 100) vol = 100;
		g_volume = vol;
		write_state();
		LOG_INFO("event VOLUME: %.3f -> %d", v, vol);
		break;
	}
	case RAOP_METADATA: {
		raopsr_metadata_t* m = va_arg(args, raopsr_metadata_t*);
		tidy(m);
		if (m) {
			char before[256];
			snprintf(before, sizeof(before), "%s", g_title);
			copy_field(g_title, m->title); copy_field(g_artist, m->artist); copy_field(g_album, m->album);
			if (strcmp(before, g_title)) { g_title_ms = wall_ms(); g_end_ms = 0; }   /* a new title; repeats are common */
			write_state();
			LOG_INFO("event METADATA: '%s' / '%s' / '%s'", g_title, g_artist, g_album);
		}
		break;
	}
	case RAOP_ARTWORK: {
		raopsr_metadata_t* m = va_arg(args, raopsr_metadata_t*);
		tidy(m);
		LOG_INFO("event ARTWORK: %s", (m && m->artwork) ? m->artwork : "(not served)");
		if (m && m->artwork) {   /* the applet reads it from the state file */
			copy_field(g_cover, m->artwork);
			g_cover_ms = uesr_cover_arrival_ms ? uesr_cover_arrival_ms : wall_ms();
			write_state();
		}
		break;
	}
	case RAOP_PROGRESS: {
		uint32_t start = va_arg(args, uint32_t), current = va_arg(args, uint32_t), end = va_arg(args, uint32_t);
		uint32_t left = end - current;   /* RTP frames wrap; the difference is right across the wrap */
		/* a finite song shorter than 2 hours; a live stream sends none or nonsense, and then nothing is known */
		if (end != start && left > 0 && left < 44100u * 7200u) {
			g_end_ms = wall_ms() + (long long) left * 1000 / 44100;
			write_state();
		}
		LOG_INFO("event PROGRESS: %u/%u/%u, ends in %u ms", start, current, end, (unsigned) ((long long) left * 1000 / 44100));
		break;
	}
	default: break;
	}
	pthread_mutex_unlock(&g_state_lock);
	va_end(args);
}

int main(int argc, char** argv) {
	char* name = (argc > 1) ? argv[1] : "UE Smart Radio";
	char* codec = (argc > 2) ? argv[2] : "wav";
	char* want_iface = (argc > 3) ? argv[3] : NULL;

	signal(SIGINT, on_signal);
	signal(SIGTERM, on_signal);
	signal(SIGPIPE, SIG_IGN);

	/* AP_LOG=error|warn|info|debug|sdebug raises the log level for the whole stack (default info) */
	const char* lv = getenv("AP_LOG");
	if (lv && *lv) {
		log_level l = debug2level((char*) lv);
		util_loglevel = raop_loglevel = main_log = l;
	}

	char* iface = NULL;
	uint32_t mask = 0;
	struct in_addr host = get_interface(want_iface, &iface, &mask);
	if (host.s_addr == INADDR_ANY || host.s_addr == 0) {
		fprintf(stderr, "no usable network interface found\n");
		return 1;
	}
	snprintf(g_host, sizeof(g_host), "%s", inet_ntoa(host));   /* for the applet's stream URL */
	unsigned char mac[6];
	read_mac(iface, mac);

	printf("UE Smart Radio AirPlay receiver: name='%s' codec=%s iface=%s host=%s mac=%02x:%02x:%02x:%02x:%02x:%02x\n",
	       name, codec, iface ? iface : "?", inet_ntoa(host),
	       mac[0], mac[1], mac[2], mac[3], mac[4], mac[5]);
	fflush(stdout);

	struct mdnsd* svr = mdnsd_start(host, false);
	if (!svr) { fprintf(stderr, "cannot start mDNS responder\n"); return 1; }
	{
		/* the hostname must be a .local name: libmdns publishes it verbatim as the A record and the SRV
		   target, and the iPhone resolves the SRV target in the .local domain. Without .local it cannot
		   resolve the host and the AirPlay connection spins and fails. */
		char hostname[64];
		snprintf(hostname, sizeof(hostname), "UESmartRadio-%02x%02x%02x.local", mac[3], mac[4], mac[5]);
		mdnsd_set_hostname(svr, hostname, host);
	}

	/* latencies: "<rtp-hold-ms>:<startup-silence-ms>[:f]" (raop_streamer.c: the number after the first ':'
	   is the startup silence, ":f" anywhere fills gaps with silence rather than stalling). An empty value
	   gives no buffer and the player underruns at the start.
	   The startup silence is sent at once when the player connects, so the player holds that much audio
	   ahead from the first second. The rtp hold alone does not: it only delays the stream, which still
	   reaches the player in real time with no cushion (with 2000:f: one 3.7 s pause 6 s into a
	   song while Standalone Radio looked up its picture). A short hold of 1 s with 2.5 s in the player is smooth
	   at startup, and 2.5 s is the cushion the player's own underrun recovery rebuilds
	   (UNDERRUN_CUSHION_MS). Tunable with AP_LATENCY without a rebuild.
	   A hold covers a network gap up to its length; it costs that much delay at start, pause and skip.
	   With a 1 s hold, when no packet came from the phone for about 2.5 s, the receiver
	   drained ("drain level:-1"), filled the gap with silence (":f", so the player saw no
	   underrun and its cushion did not help) and then dropped 218 late packets: an
	   audible stutter.
	   A hold of 2.5 s makes the receiver ask the phone to resend missing packets
	   over the longer window; the resend requests ran to thousands within
	   seconds, the link clogged, and packets were dropped as too late every
	   second.
	   The settings that follow replace both of these. */
	/* The hold is 5000 and the startup silence 5500. With a 1 s hold the receiver gave up on audio that was only late
	   and filled with silence while the player still had its 2.5 s in hand: plays with audio 1.4 to
	   1.8 s late came out as 17 to 49 pieces of silence each. The hold stays under the startup silence: a frame that
	   never comes is waited for as long as the hold, and the player must have more than that ahead. The resend
	   requests that grew into the thousands over a longer window are capped (40 frames a
	   second). The cost: the first sound, and the sound after a pause or a skip, come about 5.5 s after the phone. */
	const char* latencies = getenv("AP_LATENCY");
	if (!latencies || !*latencies) latencies = "5000:5500:f";

	/* libraop's small picture server: with it running, a cover the phone sends is kept (120 s) and its
	   address goes into the stream as StreamURL beside the title, which the AirPlay applet shows; without it
	   the cover is dropped. On the LAN IP, ports 37200-37249. */
	uint16_t pico_port = 37200;
	if (http_pico_init(host, &pico_port, 50)) printf("cover server on port %u\n", pico_port);
	else fprintf(stderr, "no cover server: covers from the phone will not be shown\n");
	fflush(stdout);
	struct raopsr_s* raop = raopsr_create(host, svr, name, "UESmartRadio1,1", mac,
	                                      codec, true /*metadata*/, false /*drift*/, true /*flush*/,
	                                      (char*) latencies, NULL /*callback context*/, raop_cb, NULL /*http_cb*/,
	                                      37000 /*port_base*/, 100 /*port_range*/, 0 /*http_length: no content-length*/);
	if (!raop) { fprintf(stderr, "cannot create RAOP receiver\n"); mdnsd_stop(svr); return 1; }

	write_state();  /* initial "stopped" so the applet has a file to read */
	printf("advertising _raop._tcp as '%s' - ready for AirPlay\n", name);
	fflush(stdout);

	while (running) {
		sleep(5);   /* a signal ends the sleep at once */
		if (running && !mdns_group_on(iface)) mdns_group_join(host);
	}
	if (mc_sock >= 0) close(mc_sock);

	LOG_INFO("shutting down");
	raopsr_delete(raop);
	http_pico_close();
	mdnsd_stop(svr);
	return 0;
}
