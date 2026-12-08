/*
 * Generic cached SVG artwork endpoint for Jive applets and paired browsers.
 * A bounded short-lived child process uses Mongoose for HTTP, the running sbproxy for
 * HTTPS, and the separate svgpngrenderer executable for local-file conversion.
 * The management server event loop only accepts jobs and delivers their
 * results.
 */
#define _POSIX_C_SOURCE 200809L
#include "image_render.h"
#include "settings.h"
#include "../../common/http_trace.h"
#include "auth.h"
#include "remote.h"
#include "../../common/public_address.h"
#include <arpa/inet.h>
#include <ctype.h>
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <netdb.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#define SVG_LIMIT (1024u * 1024u)
#define IMAGE_LIMIT (8u * 1024u * 1024u)
#define PNG_LIMIT (2u * 1024u * 1024u)
#define URL_LIMIT 4096
#define CACHE_LIMIT (20u * 1024u * 1024u)
#define CACHE_TTL (7 * 86400)
#define WAITER_LIMIT 2

/* custom: cache rule begin (this block compiles on its own, so a test can include it)
 *
 * Two pools in the picture cache. The request carries only the address,
 * the width and the height, so the size is the one sign of what a picture is:
 * the stock skin asks for menu icons and station logos in lists at 41 x 41
 * (QVGAbaseSkinApplet.lua THUMB_SIZE), and for Now Playing at 143 (Small
 * Art), 154 (browse), 240 (Large Art) and 120 (the track popup). A picture
 * asked for larger than COVER_SIDE on either side therefore goes to a short
 * pool of its own (folder SHORT_POOL in the cache): song covers, seen once,
 * then push out only each other, never the menu icons and logos of the main
 * pool, which keeps the author's limits (CACHE_LIMIT, MAIN_ENTRIES,
 * CACHE_TTL). A station logo is also shown on Now Playing at 143, so it lands
 * in the short pool too; when it is asked for again later than PROMOTE_AFTER
 * after its writing (after a reboot, when the interface's own memory cache is
 * empty), it is moved into the main pool by a rename. A song's cover asked
 * twice within a few minutes (the coming cover, then the cover on screen) is
 * not moved. SHORT_ENTRIES at about 15 songs an hour is about three hours of
 * listening; a 143-pixel cover is about 40 to 45 KB (the author's 110 to
 * 125 KB at 240 pixels, scaled by area), so 48 of them are about 2 MB, and
 * SHORT_LIMIT holds about 32 Large Art covers of 125 KB: 6% of the 67 MB
 * data volume. A cover that falls out is fetched and made again if asked. */
#define COVER_SIDE 96
#define SHORT_POOL "short"
#define SHORT_ENTRIES 48u
#define SHORT_LIMIT (4u * 1024u * 1024u)
#define SHORT_TTL (2 * 86400)
#define PROMOTE_AFTER (30 * 60)
#define MAIN_ENTRIES 256u

/** 1 when a picture asked for at this size belongs to the short pool. */
static int cache_short_pool(long width, long height, int one_pool)
{
	return !one_pool && (width > COVER_SIDE || height > COVER_SIDE);
}

/** The author's eviction test, with the pool's limits as parameters: 1 when
 * the oldest remaining entry may stay, the new picture counted in. */
static int cache_entry_stays(size_t bytes_with_new, unsigned entries_left,
			     long age, size_t max_bytes, unsigned max_entries,
			     long ttl)
{
	return bytes_with_new <= max_bytes && entries_left < max_entries &&
	       age <= ttl;
}

/** 1 when a hit in the short pool moves the picture into the main pool. */
static int cache_promote(long age)
{
	return age > PROMOTE_AFTER;
}
/* custom: cache rule end */

/* custom: the job's working files (the download, the renderer's output
 * and its temporary) in RAM, in RAM_JOB_ROOT, instead of in a job folder on
 * the flash volume. A download that grows past RAM_INPUT_LIMIT (or declares
 * more) is moved to the flash job folder midway, so the 8 MiB input limit on
 * flash stays as it was. Only the final picture reaches flash: one write of
 * the PNG into the pool's .pending, renamed into place. */
#define RAM_JOB_ROOT "/tmp/standalonebase"
/* custom: 128 KiB, down from 512 KiB to save RAM. /tmp is
 * ramfs, so the download's bytes up to this size are RAM for the job's
 * length, with about 6 MB free while the radio plays. The covers asked for
 * most (Pandora's 130 x 130, the 143 x 143 lookups) are 3 to 8 KB, a
 * 500 x 500 cover is tens of KB; a 1,500 x 1,500 cover of a few hundred KB
 * now moves to the flash job folder after its first 128 KiB, as a download
 * past 512 KiB already did. */
#define RAM_INPUT_LIMIT (128u * 1024u)

/* custom: the switches, files in the settings folder or environment
 * variables, read once (in the server, before any child process is forked).
 * image-cache-one-pool: one pool, the author's rule (two-pool cache off).
 * image-jobs-on-flash: the job folder on flash, the author's place (RAM job folder off). */
#define SWITCH_ONE_POOL "/mnt/storage/standalonebase/image-cache-one-pool"
#define SWITCH_JOBS_ON_FLASH "/mnt/storage/standalonebase/image-jobs-on-flash"
static int image_one_pool(void)
{
	static int on = -1;
	if (on < 0)
		on = (getenv("SB_IMAGE_ONE_POOL") ||
		      !access(SWITCH_ONE_POOL, F_OK)) ? 1 : 0;
	return on;
}
static int image_jobs_on_flash(void)
{
	static int on = -1;
	if (on < 0)
		on = (getenv("SB_IMAGE_JOBS_ON_FLASH") ||
		      !access(SWITCH_JOBS_ON_FLASH, F_OK)) ? 1 : 0;
	return on;
}

typedef struct {
	char normalized[URL_LIMIT], host[254], path[URL_LIMIT];
	unsigned port;
	int https;
} ImageUrl;

/* Set only in a forked firmware preparer, never in the web event loop. */
static int firmware_fetch;

typedef struct {
	unsigned status, size, cached, fallback_failed;
} Result;

static struct { char key[65]; uint64_t until; } fallback_backoff[16];
static unsigned fallback_backoff_next;
static struct {
	pid_t pid;
	int pipe;
	unsigned long clients[WAITER_LIMIT];
	unsigned clients_count;
	int head[WAITER_LIMIT];
	char key[65], directory[128];
    char trace_parent[80];
	unsigned char *data;
	size_t received;
	uint64_t deadline;
	size_t input_limit;
    int fallback_suppressed;
} job;

/* custom: Set by the server for a job in RAM and inherited by its
 * child process: the flash folder a large download is moved to (empty when the job
 * is on flash), and the RAM size past which it is moved. job_input_path is
 * the child process's own input path buffer (JOB_PATH_CAPACITY bytes), rewritten
 * when the download moves. */
#define JOB_PATH_CAPACITY 180
static char job_spill_dir[128];
static size_t job_spill_at;
static char *job_input_path;
static int cache_directory(char *path, size_t capacity);

/** Compare an HTTP token without reading beyond its bounded Mongoose string. */
static int equal(struct mg_str s, const char *text)
{
	return s.len == strlen(text) && !memcmp(s.buf, text, s.len);
}

/** Parse a bounded decimal header without accepting signs, suffixes or
 * overflow. */
static size_t header_size(struct mg_str value)
{
	size_t result = 0;
	if (!value.len)
		return (size_t)-1;
	for (size_t i = 0; i < value.len; i++) {
		if (value.buf[i] < '0' || value.buf[i] > '9' ||
		    result > IMAGE_LIMIT)
			return (size_t)-1;
		result = result * 10 + (size_t)(value.buf[i] - '0');
	}
	return result;
}

/** Return a generic error without URLs, credentials, input data or local paths.
 */
static void image_error(struct mg_connection *c, unsigned code)
{
	const char *message =
		code == 400   ? "Invalid image request"
		: code == 401 ? "Browser pairing required"
		: code == 403 ? "Image access or destination rejected"
		: code == 405 ? "Method not allowed"
		: code == 413 ? "Image exceeds input limit"
		: code == 415 ? "Malformed or unsupported image"
		: code == 503 ? "Image resource limit or renderer unavailable"
		: code == 504 ? "Image operation timed out"
			      : "Image download failed";
	mg_http_reply(
		c,
		(int)code,
		"Content-Type: application/json\r\nCache-Control: no-store\r\n"
		"X-Content-Type-Options: nosniff\r\nReferrer-Policy: "
		"no-referrer\r\nConnection: close\r\n",
		"{\"error\":\"%s\"}",
		message);
	c->is_draining = 1;
}

/** Normalize a strict credential-free HTTP(S) URL with ordinary service ports.
 */
static int parse_url(const char *text, ImageUrl *u)
{
	const char *p, *end, *tail, *colon;
	size_t n;
	memset(u, 0, sizeof *u);
	if (!text || strlen(text) >= URL_LIMIT)
		return 0;
	for (p = text; *p; p++)
		if ((unsigned char)*p <= 32 || (unsigned char)*p >= 127 ||
		    *p == '\\' || *p == '#')
			return 0;
	if (!strncasecmp(text, "https://", 8)) {
		u->https = 1;
		p = text + 8;
	} else if (!strncasecmp(text, "http://", 7))
		p = text + 7;
	else
		return 0;
	end = p + strcspn(p, "/?");
	colon = memchr(p, ':', (size_t)(end - p));
	n = (size_t)((colon ? colon : end) - p);
	if (!n || n >= sizeof u->host)
		return 0;
	for (size_t i = 0; i < n; i++) {
		unsigned char c = (unsigned char)p[i];
		if (!isalnum(c) && c != '-' && c != '.')
			return 0;
		u->host[i] = (char)tolower(c);
	}
	if (u->host[0] == '.' || u->host[n - 1] == '.')
		return 0;
	u->port = u->https ? 443 : 80;
	if (colon &&
	    ((size_t)(end - colon - 1) != (u->https ? 3u : 2u) ||
	     memcmp(colon + 1, u->https ? "443" : "80", u->https ? 3 : 2)))
		return 0;
	tail = *end ? end : "/";
	if (snprintf(u->path,
		     sizeof u->path,
		     "%s%s",
		     *tail == '?' ? "/" : "",
		     tail) >= (int)sizeof u->path)
		return 0;
	if (snprintf(u->normalized,
		     sizeof u->normalized,
		     "%s://%s%s",
		     u->https ? "https" : "http",
		     u->host,
		     u->path) >= (int)sizeof u->normalized)
		return 0;
	return 1;
}

/** Resolve and pin a public IPv4 address; the child process can block during DNS. */
static int resolve_public(const ImageUrl *u, char ip[INET_ADDRSTRLEN])
{
	struct addrinfo hints = {0}, *addresses = NULL;
	int ok = 0;
#ifdef SB_IMAGE_TESTING
	/* Test-only origin mapping is absent from release binaries. */
	if ((!strcmp(u->host, "image.test") || !strcmp(u->host,"fallback.test")) && getenv("SB_IMAGE_TEST_IP")) {
		snprintf(ip, INET_ADDRSTRLEN, "%s", getenv("SB_IMAGE_TEST_IP"));
		return 1;
	}
#endif
	hints.ai_family = AF_INET;
	hints.ai_socktype = SOCK_STREAM;
	if (getaddrinfo(u->host, NULL, &hints, &addresses))
		return 0;
	for (struct addrinfo *a = addresses; a; a = a->ai_next) {
		struct in_addr address =
			((struct sockaddr_in *)a->ai_addr)->sin_addr;
		if (!sb_public_ipv4((unsigned char *)&address)) {
			ok = 0;
			break;
		}
		if (!ok && inet_ntop(AF_INET, &address, ip, INET_ADDRSTRLEN))
			ok = 1;
	}
	freeaddrinfo(addresses);
	return ok;
}

typedef struct {
	char *body;
	size_t size;
	unsigned status;
    int upstream_status;
	int done, capability;
	char location[URL_LIMIT];
	FILE *stream;
	size_t remaining, chunk_remaining;
	int detached, chunked, chunk_end;
	size_t limit;
	mg_sha1_ctx firmware_sha1;
	mg_sha256_ctx firmware_sha256;
    unsigned char digest1[20], digest256[32];
    sb_http_trace trace;
    size_t spill_at; /* custom: RAM bytes before the move to flash */
} Fetch;

/* custom: Move the download written so far from the RAM job folder to
 * the flash job folder and go on writing there; the RAM copy is removed. */
static int spill_to_flash(Fetch *f)
{
	char path[JOB_PATH_CAPACITY];
	unsigned char buffer[8192];
	struct stat st;
	size_t copied = 0, n;
	FILE *in, *out;
	int fd;
	if (!job_input_path || !job_spill_dir[0] ||
	    snprintf(path, sizeof path, "%s/input.svg", job_spill_dir) >=
		    (int)sizeof path ||
	    !strcmp(path, job_input_path) ||
	    (mkdir(job_spill_dir, 0700) && errno != EEXIST) ||
	    lstat(job_spill_dir, &st) || !S_ISDIR(st.st_mode))
		return 0;
	fd = open(path, O_WRONLY | O_CREAT | O_TRUNC | O_NOFOLLOW, 0600);
	if (fd < 0)
		return 0;
	out = fdopen(fd, "wb");
	if (!out) {
		close(fd);
		return 0;
	}
	in = fflush(f->stream) ? NULL : fopen(job_input_path, "rb");
	if (in) {
		while ((n = fread(buffer, 1, sizeof buffer, in)) > 0 &&
		       fwrite(buffer, 1, n, out) == n)
			copied += n;
		fclose(in);
	}
	if (!in || copied != f->size || fflush(out)) {
		fclose(out);
		unlink(path);
		return 0;
	}
	fclose(f->stream);
	unlink(job_input_path);
	f->stream = out;
	strcpy(job_input_path, path);
	f->spill_at = 0;
	job_spill_at = 0;
	fprintf(stderr, "[image] download past %u bytes, moved to flash\n",
		(unsigned)RAM_INPUT_LIMIT);
	return 1;
}

/* Consume an HTTP entity into the private job file, keeping only a network
 * window in memory. Supports length, chunked and connection-close framing. */
static void stream_body(struct mg_connection *c, Fetch *f)
{
	while (c->recv.len && !f->done) {
		if (f->chunked && !f->chunk_remaining) {
			if (f->chunk_end) {
				if (c->recv.len < 2) return;
				if (memcmp(c->recv.buf, "\r\n", 2)) goto invalid;
				mg_iobuf_del(&c->recv, 0, 2);
				f->chunk_end = 0;
			}
			size_t i = 0, value = 0, digits = 0;
			while (i + 1 < c->recv.len && !(c->recv.buf[i] == '\r' && c->recv.buf[i+1] == '\n')) i++;
			if (i + 1 >= c->recv.len) { if (c->recv.len > 128) goto invalid; return; }
			if (i > 128) goto invalid;
			for (size_t j = 0; j < i && c->recv.buf[j] != ';'; j++) {
				unsigned char ch = c->recv.buf[j];
				unsigned d = ch >= '0' && ch <= '9' ? ch-'0' : ch >= 'a' && ch <= 'f' ? ch-'a'+10 : ch >= 'A' && ch <= 'F' ? ch-'A'+10 : 16;
				if (d > 15) goto invalid;
                if (value > f->limit/16) goto too_large;
				value = value * 16 + d; digits++;
			}
			if (!digits) goto invalid;
			mg_iobuf_del(&c->recv, 0, i+2);
			if (!value) { f->done=1; c->is_closing=1; return; }
			if (value > f->limit-f->size) goto too_large;
			f->chunk_remaining=value;
		}
		size_t count=c->recv.len;
		if (f->chunked && count > f->chunk_remaining) count=f->chunk_remaining;
		if (!f->chunked && count > f->remaining) count=f->remaining;
		if (count > f->limit-f->size) goto too_large;
		/* custom: a download past the RAM size (or declared past it)
		 * moves to the flash job folder before this write. */
		if (f->spill_at && count &&
		    (f->size + count > f->spill_at ||
		     (!f->chunked && f->remaining != (size_t)-1 &&
		      f->size + f->remaining > f->spill_at)) &&
		    !spill_to_flash(f)) { f->status=503; goto stop; }
		if (count && fwrite(c->recv.buf,1,count,f->stream) != count) { f->status=503; goto stop; }
		if (firmware_fetch) {
			mg_sha1_update(&f->firmware_sha1, c->recv.buf, count);
			mg_sha256_update(&f->firmware_sha256, c->recv.buf, count);
		}
		f->size += count;
		mg_iobuf_del(&c->recv,0,count);
		if (f->chunked) { f->chunk_remaining-=count; if (!f->chunk_remaining) f->chunk_end=1; }
		else if (f->remaining != (size_t)-1) {
			f->remaining-=count;
			if (!f->remaining) { f->done=1; c->is_closing=1; return; }
		}
	}
	return;
too_large:
	f->status=413; goto stop;
invalid:
	f->status=502;
stop:
	f->done=1; c->is_closing=1;
}

/** Receive bounded HTTP data with the existing Mongoose client implementation.
 */
static void fetch_event(struct mg_connection *c, int event, void *data)
{
	Fetch *f = c->fn_data;
	if (f->detached) {
		if (event == MG_EV_READ && !f->done) stream_body(c,f);
		if ((event == MG_EV_ERROR || event == MG_EV_CLOSE) && !f->done) {
			if (event == MG_EV_ERROR || f->chunked || f->remaining != (size_t)-1) f->status=502;
			f->done=1;
		}
		return;
	}
	if (event == MG_EV_READ && c->recv.len > (f->stream && f->limit<SVG_LIMIT ? f->limit : SVG_LIMIT) + 16384u) {
		f->status = 413;
		f->done = 1;
		c->is_closing = 1;
	} else if (event == MG_EV_HTTP_HDRS) {
		struct mg_http_message *m = data;
        f->upstream_status=mg_http_status(m);
        sb_trace_header(&f->trace,mg_http_status(m),"",0);
        const char *names[]={"Content-Type","Content-Length","Location"};
        for (unsigned i=0;i<3;i++) {
            struct mg_str *v=mg_http_get_header(m,names[i]);
            if (v) {
                char line[600];int n=snprintf(line,sizeof line,"%s: %.*s",names[i],(int)(v->len>512 ? 512 : v->len),v->buf);
                sb_trace_header(&f->trace,0,line,(size_t)n);
            }
        }
		struct mg_str *length = mg_http_get_header(m, "Content-Length");
		if (length && header_size(*length) > (f->stream ? f->limit : SVG_LIMIT)) {
			f->status = 413;
			f->done = 1;
			c->is_closing = 1;
		}
		if (f->stream && !f->done && mg_http_status(m)==200) {
			struct mg_str *encoding=mg_http_get_header(m,"Transfer-Encoding");
			if (encoding && !equal(*encoding,"chunked")) { f->status=502; f->done=1; c->is_closing=1; return; }
			f->status=200;
			f->remaining=length ? header_size(*length) : (size_t)-1;
			f->chunked=encoding != NULL;
			f->detached=1;
			mg_iobuf_del(&c->recv,0,(size_t)(m->body.buf-m->message.buf));
			stream_body(c,f);
			if (!f->chunked && !f->remaining) { f->done=1; c->is_closing=1; }
		}
	} else if (event == MG_EV_HTTP_MSG && !f->done) {
		struct mg_http_message *m = data;
		struct mg_str *location = mg_http_get_header(m, "Location");
		struct mg_str *capability =
			mg_http_get_header(m, "X-SB-Public-Fetch");
		f->status = (unsigned)mg_http_status(m);
		f->capability = capability && equal(*capability, "1");
		if (location && location->len < sizeof f->location)
			snprintf(f->location,
				 sizeof f->location,
				 "%.*s",
				 (int)location->len,
				 location->buf);
		if (m->body.len > SVG_LIMIT)
			f->status = 413;
		else if (f->status == 200) {
			f->body = malloc(m->body.len + 1);
			if (!f->body)
				f->status = 503;
			else {
				memcpy(f->body, m->body.buf, m->body.len);
				f->body[m->body.len] = 0;
				f->size = m->body.len;
			}
		}
		f->done = 1;
		c->is_closing = 1;
	} else if (event == MG_EV_ERROR || event == MG_EV_CLOSE) {
		if (!f->done) {
			f->status = 502;
			f->done = 1;
		}
	}
}

/** Fetch once over plain HTTP; TLS is exclusively the existing proxy's job. */
static Fetch fetch_once(const char *address,
			const char *host,
			const char *path,
			int public_only,
			uint64_t deadline, const char *file, const char *parent)
{
	struct mg_mgr mgr;
	Fetch f = {0};
	if (firmware_fetch) {
		mg_sha1_init(&f.firmware_sha1);
		mg_sha256_init(&f.firmware_sha256);
	}
	if (file) {
		f.limit=job.input_limit;
		/* custom: only the picture job's own input may move to flash */
		if (file == job_input_path) f.spill_at=job_spill_at;
		int fd=open(file,O_WRONLY|O_CREAT|O_TRUNC|O_NOFOLLOW,0600);
		if (fd < 0) { f.status=503; return f; }
		f.stream=fdopen(fd,"wb");
		if (!f.stream) { close(fd); f.status=503; return f; }
	}
    char trace_url[URL_LIMIT+300];
    snprintf(trace_url,sizeof trace_url,"http://%s%s",host,path);
    sb_trace_begin(&f.trace,"image-fetch","GET",trace_url,parent);
	mg_mgr_init(&mgr);
	struct mg_connection *c =
		mg_http_connect(&mgr, address, fetch_event, &f);
	if (!c) {
		f.status = 503;
		f.done = 1;
	} else
		mg_printf(
			c,
			"GET %s HTTP/1.1\r\nHost: %s\r\nAccept: "
			"image/png,image/jpeg,image/svg+xml\r\n"
			"User-Agent: StandaloneBaseSVG/1.0 "
			"(+https://github.com/ssbrandsma/SBStandaloneBase)\r\n"
			"Accept-Encoding: identity\r\n%sConnection: "
			"close\r\nX-SB-Trace-Id: %s\r\n\r\n",
			path,
			host,
			public_only ? (firmware_fetch ?
			"X-SB-Public-Fetch: 1\r\nX-SB-Firmware-Fetch: 1\r\n" :
			"X-SB-Public-Fetch: 1\r\n") : "",f.trace.id);
	while (!f.done && mg_millis() < deadline)
		mg_mgr_poll(&mgr, 20);
	if (!f.done) {
		f.status = 504;
		f.done = 1;
	}
	mg_mgr_free(&mgr);
	if (f.stream && fclose(f.stream)) f.status=503;
	if (firmware_fetch) {
		mg_sha1_final(f.digest1, &f.firmware_sha1);
		mg_sha256_final(f.digest256, &f.firmware_sha256);
	}
	f.stream=NULL;
    sb_trace_end(&f.trace,(int)f.status,(unsigned long long)f.size,f.status>=400 ? "image HTTP fetch failed" : NULL);
	return f;
}

/** Download with per-hop validation and a single overall eight-second deadline.
 */
static Fetch download_bounded(ImageUrl u, const char *file, const char *parent, unsigned timeout_ms)
{
	uint64_t deadline = mg_millis() + timeout_ms;
	Fetch f = {0};
	for (unsigned hop = 0; hop <= 3; hop++) {
		char ip[INET_ADDRSTRLEN], address[128], path[URL_LIMIT + 16];
		if (!resolve_public(&u, ip)) {
            sb_trace_log("event=dns id=%s host=%s error=\"resolution failed or destination rejected\"",parent,u.host);
			f.status = 403;
			return f;
		}
		if (u.https) {
			const char *proxy = getenv("SB_IMAGE_PROXY_URL");
			if (!proxy)
				proxy = "http://127.0.0.1:8765";
			/* Require the opt-in SSRF guard before sending a source
			 * URL. */
			f = fetch_once(
				proxy, "127.0.0.1", "/health", 0, deadline, NULL,parent);
			free(f.body);
			f.body = NULL;
			if (f.status != 200 || !f.capability) {
				f.status = 503;
				return f;
			}
			if (snprintf(path,
				     sizeof path,
				     "/https/%s%s",
				     u.host,
				     u.path) >= (int)sizeof path) {
				f.status = 400;
				return f;
			}
			f = fetch_once(
				proxy, "127.0.0.1", path, 1, deadline, file,parent);
            goto redirect_handling;
		}
		unsigned port = 80;
#ifdef SB_IMAGE_TESTING
		if (!strcmp(u.host, "image.test") &&
		    getenv("SB_IMAGE_TEST_PORT"))
			port = (unsigned)atoi(getenv("SB_IMAGE_TEST_PORT"));
#endif
		snprintf(address, sizeof address, "http://%s:%u", ip, port);
		f = fetch_once(address, u.host, u.path, 0, deadline, file,parent);
redirect_handling:
		if (f.status < 300 || f.status >= 400)
			return f;
		if (hop == 3 || !f.location[0]) {
			f.status = 502;
			return f;
		}
		char next[URL_LIMIT];
		int length;
		if (f.location[0] == '/' && f.location[1] != '/')
			length = snprintf(next,
					  sizeof next,
					  "%s://%s%s",
					  u.https ? "https" : "http",
					  u.host,
					  f.location);
		else
			length = snprintf(next, sizeof next, "%s", f.location);
		if (length < 0 || length >= (int)sizeof next) {
			f.status = 403;
			return f;
		}
		if (!parse_url(next, &u)) {
			f.status = 403;
			return f;
		}
	}
	f.status = 502;
	return f;
}

/** Validate a firmware source using the existing strict HTTP(S) URL parser. */
int sb_fetch_public_url_valid(const char *url)
{
	ImageUrl parsed;
	return parse_url(url, &parsed);
}

/** Stream a public firmware source in a child, reusing the image transport.
 * path is a private temporary file; received gets the actual byte count.
 * The caller validates the trusted digest and native container separately.
 */
int sb_fetch_firmware_file(const char *url, const char *path, unsigned *received,
                           char sha1[41], char sha256[65])
{
	ImageUrl parsed;
	if (!parse_url(url, &parsed))
		return 400;
	firmware_fetch = 1;
	job.input_limit = 24u * 1024u * 1024u;
	Fetch result = download_bounded(parsed, path, "firmware", 300000);
	*received = result.size;
	for (unsigned i = 0; i < 20; i++)
		snprintf(sha1 + i * 2, 3, "%02x", result.digest1[i]);
	for (unsigned i = 0; i < 32; i++)
		snprintf(sha256 + i * 2, 3, "%02x", result.digest256[i]);
	free(result.body);
	return (int)result.status;
}

/** Select extended storage only, with an explicit host-test override. */
static int cache_directory(char *path, size_t capacity)
{
	const char *override = getenv("SB_IMAGE_CACHE_ROOT");
	if (override && *override) {
		if (strlen(override) >= capacity)
			return 0;
		strcpy(path, override);
	} else {
		FILE *f = fopen("/proc/mounts", "r");
		char line[512], dev[128], mount[128], type[32];
		int found = 0;
		if (!f)
			return 0;
		while (fgets(line, sizeof line, f))
			if (sscanf(line,
				   "%127s %127s %31s",
				   dev,
				   mount,
				   type) == 3 &&
			    !strcmp(mount, "/mnt/sbdata") &&
			    (!strcmp(dev, "ubi0:sbdata") || !strcmp(dev, "/dev/ubi0_5")) &&
			    (!strcmp(type, "ubifs") ||
			     !strcmp(type, "sbubifs")))
				found = 1;
		fclose(f);
		if (!found)
			return 0;
		if (mkdir("/mnt/sbdata/cache", 0700) && errno != EEXIST)
			return 0;
		struct stat parent;
		if (lstat("/mnt/sbdata/cache", &parent) ||
		    !S_ISDIR(parent.st_mode))
			return 0;
		snprintf(path, capacity, "/mnt/sbdata/cache/svg-render");
	}
	if (mkdir(path, 0700) && errno != EEXIST)
		return 0;
	struct stat st;
	return !lstat(path, &st) && S_ISDIR(st.st_mode);
}

/** Read a bounded regular PNG file; never follow a cached symlink. */
static unsigned char *read_png(const char *path, size_t *size)
{
	struct stat st;
	int fd = open(path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK);
	unsigned char *data = NULL;
	*size = 0;
	if (fd < 0)
		return NULL;
	if (fstat(fd, &st) || !S_ISREG(st.st_mode) || st.st_size < 33 ||
	    st.st_size > PNG_LIMIT)
		goto done;
	data = malloc((size_t)st.st_size);
	if (!data)
		goto done;
	while (*size < (size_t)st.st_size) {
		ssize_t n = read(fd, data + *size, (size_t)st.st_size - *size);
		if (n < 0 && errno == EINTR)
			continue;
		if (n <= 0)
			break;
		*size += (size_t)n;
	}
	if (*size != (size_t)st.st_size ||
	    memcmp(data, "\211PNG\r\n\032\n", 8)) {
		free(data);
		data = NULL;
	}
done:
	close(fd);
	return data;
}

typedef struct {
	char name[69];
	time_t time;
	off_t size;
} CacheEntry;

/** Sort cached PNGs oldest-first without touching their access timestamps. */
static int oldest_first(const void *a, const void *b)
{
	const CacheEntry *x = a, *y = b;
	return x->time < y->time ? -1 : x->time > y->time;
}

/** Evict oldest entries before atomic publication; cache failures are nonfatal.
 */
/* custom: the pool's limits are parameters (the author's constants for
 * the main pool, the short pool's own for Now Playing pictures). */
static void cache_publish(const char *directory,
			  const char *target,
			  const unsigned char *data,
			  size_t size, size_t max_bytes, unsigned max_entries,
			  long ttl)
{
	CacheEntry entries[256];
	unsigned count = 0;
	size_t total = 0;
	char path[1024], pending[1024];
	struct dirent *entry;
	DIR *dir = opendir(directory);
	if (!dir)
		return;
	while ((entry = readdir(dir))) {
		struct stat st;
		if (strlen(entry->d_name) != 68 ||
		    strcmp(entry->d_name + 64, ".png") ||
		    strspn(entry->d_name, "0123456789abcdef") != 64)
			continue;
		/* custom: a folder of more than 256 entries (a moved-in
		 * picture can make 257) stopped the cache for good, neither
		 * storing nor evicting; the oldest of the 256 read
		 * are evicted instead. */
		if (count == 256)
			break;
		snprintf(path, sizeof path, "%s/%s", directory, entry->d_name);
		if (lstat(path, &st) || !S_ISREG(st.st_mode))
			continue;
		strcpy(entries[count].name, entry->d_name);
		entries[count].time = st.st_mtime;
		entries[count].size = st.st_size;
		total += (size_t)st.st_size;
		count++;
	}
	closedir(dir);
	qsort(entries, count, sizeof entries[0], oldest_first);
	for (unsigned i = 0; i < count; i++) {
		if (cache_entry_stays(total + size, count - i,
				      (long)(time(NULL) - entries[i].time),
				      max_bytes, max_entries, ttl))
			break;
		snprintf(path,
			 sizeof path,
			 "%s/%.68s",
			 directory,
			 entries[i].name);
		if (!unlink(path))
			total -= (size_t)entries[i].size;
	}
	if (total + size > max_bytes)
		return;
	snprintf(pending, sizeof pending, "%s/.pending", directory);
	struct stat pending_stat;
	if (!lstat(pending, &pending_stat) && S_ISREG(pending_stat.st_mode) &&
	    time(NULL) - pending_stat.st_mtime > 60)
		unlink(pending);
	int fd = open(pending, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW, 0600);
	if (fd < 0)
		return;
	size_t written = 0;
	while (written < size) {
		ssize_t n = write(fd, data + written, size - written);
		if (n < 0 && errno == EINTR)
			continue;
		if (n <= 0)
			break;
		written += (size_t)n;
	}
	int closed = close(fd);
	if (written != size || closed || rename(pending, target))
		unlink(pending);
}

/** Write a complete pipe/file payload, retrying interrupted system calls. */
static int write_all(int fd, const void *data, size_t size)
{
	const unsigned char *p = data;
	while (size) {
		ssize_t n = write(fd, p, size);
		if (n < 0 && errno == EINTR)
			continue;
		if (n <= 0)
			return 0;
		p += n;
		size -= (size_t)n;
	}
	return 1;
}

/** Execute local-file conversion without a shell; watchdog kills the whole
 * group. */
static unsigned
convert_file(const char *input, const char *output, int width, int height, const char *trace_id, int *exit_code)
{
	char executable[1024], w[16], h[16];
	const char *override = getenv("SB_IMAGE_RENDERER");
	if (override)
		snprintf(executable, sizeof executable, "%s", override);
	else {
		ssize_t n = readlink(
			"/proc/self/exe", executable, sizeof executable - 1);
		if (n <= 0)
			return 503;
		executable[n] = 0;
		char *slash = strrchr(executable, '/');
		if (!slash ||
		    (size_t)(slash - executable) + sizeof "/svgpngrenderer" >=
			    sizeof executable)
			return 503;
		strcpy(slash + 1, "svgpngrenderer");
	}
	snprintf(w, sizeof w, "%d", width);
	snprintf(h, sizeof h, "%d", height);
	pid_t pid = fork();
	if (pid < 0)
		return 503;
	if (!pid) {
        setenv("SB_IMAGE_TRACE_ID",trace_id,1);
		execl(executable,
		      executable,
		      "--input",
		      input,
		      "--output",
		      output,
		      "--width",
		      w,
		      "--height",
		      h,
		      (char *)NULL);
		_exit(127);
	}
	int status;
	while (waitpid(pid, &status, 0) < 0)
		if (errno != EINTR)
			return 503;
	if (!WIFEXITED(status))
		return 503;
    int code=WEXITSTATUS(status);
    *exit_code=code;
    if (code) sb_trace_log("event=image_renderer id=%s category=%s exit=%d",trace_id,
        code==69 ? "unsupported_format" : code==65 ? "invalid_image" :
        code==74 ? "decoder_failure" : code==73 ? "encoding_failure" :
        code==75 ? "resource_limit" : "renderer_unavailable",code);
	return WEXITSTATUS(status) == 0	   ? 200
	       : (WEXITSTATUS(status) == 65 || WEXITSTATUS(status) == 69 || WEXITSTATUS(status) == 74) ? 415
					   : 503;
}

/* Fallback URLs must be public and credential-free. Query keys are checked
 * after decoding, so percent-encoded credential names cannot bypass policy. */
static int fallback_source_safe(const ImageUrl *source, const ImageUrl *service) {
    char ip[INET_ADDRSTRLEN];
    if (!strcmp(source->host,"api.lms-community.org") || !strcmp(source->host,service->host)) return 0;
    if (!resolve_public(source,ip)) return 0;
    const char *query=strchr(source->path,'?');
    if (query) {
        char decoded[URL_LIMIT];
        int n=mg_url_decode(query+1,strlen(query+1),decoded,sizeof decoded,1);
        if (n<0 || (size_t)n!=strlen(decoded)) return 0;
        for (int i=0;i<n;i++) decoded[i]=(char)tolower((unsigned char)decoded[i]);
        const char *secret[]={"token","auth","signature","credential","secret","password","api_key","apikey","session","cookie","jwt","sig=","key=","code="};
        for (unsigned i=0;i<sizeof secret/sizeof *secret;i++) if (strstr(decoded,secret[i])) return 0;
        /* Unknown query keys may carry opaque credentials. Only ordinary image
         * sizing/version parameters are eligible for sharing externally. */
        char *cursor=decoded;
        while (*cursor) {
            char *end=strchr(cursor,'&');if (end) *end=0;
            char *value=strchr(cursor,'=');if (!value) return 0;*value=0;
            const char *allowed[]={"w","h","width","height","size","format","quality","fit","crop","auto","v","lang"};
            int known=0;
            for (unsigned i=0;i<sizeof allowed/sizeof *allowed;i++) if (!strcmp(cursor,allowed[i])) known=1;
            if (!known) return 0;
            if (!end) break;
            cursor=end+1;
        }
    }
    return 1;
}
static int fallback_url(const ImageUrl *source, const Settings *settings, int width, int height, ImageUrl *out) {
    ImageUrl service;
    const char *base=settings->artwork_external_fallback_base_url;
    if (!parse_url(base,&service) || !service.https || strchr(base,'?') || base[strlen(base)-1]!='/') return 0;
    if (!fallback_source_safe(source,&service)) return 0;
    char text[URL_LIMIT]; size_t used=strlen(base);
    memcpy(text,base,used);
    const unsigned char *p=(const unsigned char *)source->normalized;
    for (;*p;p++) {
        int plain=isalnum(*p) || *p=='-' || *p=='_' || *p=='.' || *p=='~';
        if (used+(plain ? 1u : 3u)+16>=sizeof text) return 0;
        if (plain) text[used++]=(char)*p;
        else { snprintf(text+used,4,"%%%02X",*p);used+=3; }
    }
    /* Width is never greater than the display's smaller bound: portrait and
     * square results stay bounded before the final local aspect-fit pass. */
    unsigned bound=(unsigned)(width<height ? width : height);
    if (bound>240) bound=240;
    snprintf(text+used,sizeof text-used,"?w=%u",bound);
    return parse_url(text,out);
}
/* A rejected XML/SVG must not bypass the existing SVG feature/security
 * policy through an external converter. This only classifies failure; it
 * does not change SVG parsing or rendering. */
static int rejected_xml(const char *file) {
    unsigned char bytes[512];FILE *f=fopen(file,"rb");if (!f) return 1;
    size_t n=fread(bytes,1,sizeof bytes,f);fclose(f);
    size_t i=n>=3 && !memcmp(bytes,"\357\273\277",3) ? 3 : 0;
    while (i<n && isspace(bytes[i])) i++;
    return i==n || bytes[i]=='<';
}
static int raster_signature(const char *file) {
    unsigned char bytes[8];FILE *f=fopen(file,"rb");
    if (!f) return 0;
    size_t n=fread(bytes,1,sizeof bytes,f);fclose(f);
    return n!=8 ? 0 : !memcmp(bytes,"\211PNG\r\n\032\n",8) ? 1 : (bytes[0]==255 && bytes[1]==216) ? 2 : 0;
}

/** Run all blocking download, filesystem, cache and conversion work off-loop.
 */
static void worker(int pipe_fd,
		   ImageUrl *source,
		   const char *body,
		   size_t body_size,
		   int width,
		   int height)
{
	Result result = {200, 0, 0, 0};
    Settings settings; settings_load(&settings);
    int renderer_exit=-1,eligible=0,external=0;
    unsigned local_status=200;
    const char *local_reason="success";
	char directory[768] = "", target[1024], input[180], output[180];
	unsigned char *png = NULL;
	size_t png_size = 0;
	struct stat st;
	Fetch fetched = {0};
    sb_http_trace trace;
    char trace_url[URL_LIMIT+300];
    if (body) snprintf(trace_url,sizeof trace_url,"local-upload");
    else snprintf(trace_url,sizeof trace_url,"%s://%s%s",source->https ? "https" : "http",source->host,source->path);
    sb_trace_begin(&trace,"image-render","RENDER",trace_url,job.trace_parent);
	int cache = cache_directory(directory, sizeof directory);
	/* custom: a Now Playing picture is stored in the short pool,
	 * with the short pool's limits. */
	size_t pool_bytes = CACHE_LIMIT;
	unsigned pool_entries = MAIN_ENTRIES;
	long pool_ttl = CACHE_TTL;
	if (cache && cache_short_pool(width, height, image_one_pool())) {
		if (strlen(directory) + sizeof "/" SHORT_POOL < sizeof directory) {
			strcat(directory, "/" SHORT_POOL);
			if ((mkdir(directory, 0700) && errno != EEXIST) ||
			    lstat(directory, &st) || !S_ISDIR(st.st_mode))
				cache = 0;
		} else
			cache = 0;
		pool_bytes = SHORT_LIMIT;
		pool_entries = SHORT_ENTRIES;
		pool_ttl = SHORT_TTL;
	}
	snprintf(target, sizeof target, "%s/%s.png", directory, job.key);
	snprintf(input, sizeof input, "%s/input.svg", job.directory);
	snprintf(output, sizeof output, "%s/output.png", job.directory);
	job_input_path = input; /* custom: rewritten if the download moves */
	if (cache && !lstat(target, &st) && S_ISREG(st.st_mode) &&
	    time(NULL) >= st.st_mtime && time(NULL) - st.st_mtime < pool_ttl) {
		png = read_png(target, &png_size);
		if (png) {
			result.cached = 1;
			goto send;
		}
	}
	fprintf(stderr,
		"[image] cache miss; %s host=%s requested=%dx%d input_limit=%u\n",
		body ? "local" : "remote",
		body ? "upload" : source->host,
		width,
		height, (unsigned)job.input_limit);
	if (!body) {
		fprintf(stderr, "[svg-image] download start\n");
		fetched = download_bounded(*source, input,trace.id,8000);
		if (fetched.status != 200 || !fetched.size) {
			result.status = fetched.status == 403 ||
							fetched.status == 413 ||
							fetched.status == 503 ||
							fetched.status == 504
						? fetched.status
						: 502;
            eligible=fetched.status==413 && (fetched.upstream_status==200 || fetched.upstream_status==413);
            local_reason=eligible ? "payload_too_large" : "fetch_failure";
            goto local_done;
		}
		body_size = fetched.size;
		fprintf(stderr,
			"[svg-image] download complete %zu bytes\n",
			body_size);
	}
	if (body) {
		int fd = open(input, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW, 0600);
		if (fd < 0) {
			result.status = 503;
			goto send;
		}
		int ok = write_all(fd, body, body_size);
		if (close(fd) || !ok) {
			result.status = 503;
			goto send;
		}
	}
	result.status = convert_file(input, output, width, height,trace.id,&renderer_exit);
    eligible=renderer_exit==65 || renderer_exit==69 || renderer_exit==74 || renderer_exit==75;
    local_reason=renderer_exit==75 ? "decoder_resource_limit" : renderer_exit==69 ? "unsupported_format" : "conversion_failure";
local_done:
    local_status=result.status;
    if (renderer_exit==65 && rejected_xml(input)) eligible=0;
    if (result.status!=200 && !body && eligible && settings.artwork_external_fallback_enabled && job.fallback_suppressed)
        sb_trace_log("event=artwork_fallback id=%s state=skipped reason=backoff",trace.id);
    if (result.status!=200 && !body && eligible && settings.artwork_external_fallback_enabled && !job.fallback_suppressed) {
        ImageUrl fallback;
        if (fallback_url(source,&settings,width,height,&fallback)) {
            unsigned original_status=result.status;
            sb_trace_log("event=artwork_local id=%s status=%u reason=%s",trace.id,result.status,local_reason);
            sb_trace_log("event=artwork_fallback id=%s state=attempted provider=lms-community",trace.id);
            /* Release original storage before fetching the bounded replacement. */
            unlink(input);unlink(output);free(fetched.body);fetched.body=NULL;
            size_t original_limit=job.input_limit;
            job.input_limit=settings.artwork_external_fallback_max_bytes;
            if (job.input_limit>original_limit) job.input_limit=original_limit;
            Fetch replacement=download_bounded(fallback,input,trace.id,(unsigned)settings.artwork_external_fallback_timeout*1000);
            job.input_limit=original_limit;
            int replacement_exit=-1;
            unsigned converted=415;
            int format=replacement.status==200 && replacement.size ? raster_signature(input) : 0;
            int valid=format!=0;
            if (valid) converted=convert_file(input,output,width,height,trace.id,&replacement_exit);
            sb_trace_log("event=artwork_fallback_result id=%s status=%u bytes=%zu format=%s conversion=%u",trace.id,replacement.status,replacement.size,format==1 ? "image/png" : format==2 ? "image/jpeg" : "invalid",converted);
            free(replacement.body);
            if (valid && converted==200) { result.status=200;external=1; }
            else { result.status=original_status;result.fallback_failed=1; }
        } else sb_trace_log("event=artwork_fallback id=%s state=skipped reason=privacy_or_url_policy",trace.id);
    }
	if (result.status != 200)
		goto send;
	png = read_png(output, &png_size);
	if (!png) {
		result.status = external ? local_status : 503;
        result.fallback_failed=external;
		goto send;
	}
	/* custom: the working files are removed as soon as the picture is
	 * in memory, before the flash write and the delivery */
	unlink(input);
	unlink(output);
	if (cache)
		cache_publish(directory, target, png, png_size, pool_bytes,
			      pool_entries, pool_ttl);
send:
	result.size = png ? (unsigned)png_size : 0;
    sb_trace_log("event=image_result id=%s status=%u cache=%u input_bytes=%zu output_bytes=%u source=%s",trace.id,result.status,result.cached,body_size,result.size,result.cached ? "cache" : external ? "external_fallback" : "local");
    sb_trace_end(&trace,(int)result.status,result.size,result.status>=400 ? "image fetch or decode failed" : NULL);
	if (write_all(pipe_fd, &result, sizeof result) && png)
		write_all(pipe_fd, png, png_size);
	if (result.status != 200 || getenv("SB_IMAGE_DIAGNOSTICS"))
		fprintf(stderr,
			"[svg-image] result=%u cache=%u bytes=%u\n",
			result.status,
			result.cached,
			result.size);
	free(fetched.body);
	free(png);
}

/** Restrict unpaired loopback access to non-browser, literal-local-host
 * clients. */
static int local_artwork(struct mg_connection *c, struct mg_http_message *m)
{
	struct mg_str *host = mg_http_get_header(m, "Host");
	if (c->rem.is_ip6 || memcmp(c->rem.addr.ip, "\177\0\0\1", 4) || !host ||
	    mg_http_get_header(m, "Origin") ||
	    mg_http_get_header(m, "Sec-Fetch-Site"))
		return 0;
	if (equal(*host, "127.0.0.1") || equal(*host, "localhost"))
		return 1;
	if (host->len <= 10 || host->len > 15 ||
	    memcmp(host->buf, "127.0.0.1:", 10))
		return 0;
	for (size_t i = 10; i < host->len; i++)
		if (!isdigit((unsigned char)host->buf[i]))
			return 0;
	return 1;
}

/** Enforce upload body size before Mongoose buffers a complete request. */
int image_render_headers(struct mg_connection *c, struct mg_http_message *m)
{
	if (!equal(m->uri, "/api/image/render"))
		return 0;
	struct mg_str *length = mg_http_get_header(m, "Content-Length");
	if ((equal(m->method, "POST") && !length) ||
	    (length && header_size(*length) > SVG_LIMIT)) {
		image_error(c, length ? 413 : 400);
		return 1;
	}
	if (mg_http_get_header(m, "Transfer-Encoding")) {
		image_error(c, 400);
		return 1;
	}
	return 0;
}

/** Validate parameters and start or coalesce one bounded image job. */
int image_render_handle(struct mg_connection *c, struct mg_http_message *m)
{
	ImageUrl source;
	char url[URL_LIMIT], w[16], h[16], key[65];
	unsigned char digest[32];
	int post = equal(m->method, "POST"), head = equal(m->method, "HEAD");
	if (!equal(m->uri, "/api/image/render"))
		return 0;
	if (!equal(m->method, "GET") && !head && !post) {
		image_error(c, 405);
		return 1;
	}
	int session = auth_session_ok(m, NULL);
	if (!session &&
	    !(post ? remote_internal_authorized(c, m) : local_artwork(c, m))) {
		image_error(c, 401);
		return 1;
	}
	if (!auth_origin_ok(m)) {
		image_error(c, 403);
		return 1;
	}
	if (m->body.len > SVG_LIMIT) {
		image_error(c, 413);
		return 1;
	}
	int wr = mg_http_get_var(&m->query, "width", w, sizeof w);
	int hr = mg_http_get_var(&m->query, "height", h, sizeof h);
	if (wr == -1 || wr == -4)
		strcpy(w, "320");
	if (hr == -1 || hr == -4)
		strcpy(h, "320");
	if (wr == -3 || hr == -3 || (wr >= 0 && (size_t)wr != strlen(w)) ||
	    (hr >= 0 && (size_t)hr != strlen(h)) || !*w || !*h ||
	    strspn(w, "0123456789") != strlen(w) ||
	    strspn(h, "0123456789") != strlen(h)) {
		image_error(c, 400);
		return 1;
	}
	long width = strtol(w, NULL, 10), height = strtol(h, NULL, 10);
	if (width < 16 || width > 512 || height < 16 || height > 512) {
		image_error(c, 400);
		return 1;
	}
	if (post) {
		struct mg_str *type = mg_http_get_header(m, "Content-Type");
		if (!type || !equal(*type, "image/svg+xml") || !m->body.len) {
			image_error(c, 400);
			return 1;
		}
		memset(&source, 0, sizeof source);
	} else {
		int length = mg_http_get_var(&m->query, "url", url, sizeof url);
		if (length <= 0 || (size_t)length != strlen(url) ||
		    !parse_url(url, &source)) {
			image_error(c, 400);
			return 1;
		}
	}
	mg_sha256_ctx hash;
	mg_sha256_init(&hash);
	const char *version = "image-v2:area-fit-no-upscale:";
	mg_sha256_update(
		&hash, (const unsigned char *)version, strlen(version));
	mg_sha256_update(&hash,
			 (const unsigned char *)(post ? "content:" : "url:"),
			 post ? 8 : 4);
	if (post)
		mg_sha256_update(
			&hash, (const unsigned char *)m->body.buf, m->body.len);
	else
		mg_sha256_update(&hash,
				 (const unsigned char *)source.normalized,
				 strlen(source.normalized));
	char dimensions[32];
	int n = snprintf(
		dimensions, sizeof dimensions, ":%ld:%ld", width, height);
	mg_sha256_update(&hash, (unsigned char *)dimensions, (size_t)n);
	mg_sha256_final(digest, &hash);
	for (unsigned i = 0; i < 32; i++)
		snprintf(key + i * 2, 3, "%02x", digest[i]);
	/* custom: a picture already in the cache is answered here, by the
	 * server itself. It went through a child process, two settings reads
	 * and a job directory made and removed on flash, and it held the one
	 * job slot meanwhile, so that a request for another picture was
	 * refused. A hit also moves the entry's time on, at most once a day:
	 * the cache then drops the pictures least recently used, and a logo
	 * in daily use is kept (it was dropped seven days after its writing,
	 * or after 256 newer pictures). */
	/* custom: the main pool is looked at first (menu icons, logos,
	 * pictures moved in, and every entry written before the two pools);
	 * then, for a Now Playing size, the short pool. A short-pool hit later
	 * than PROMOTE_AFTER after its writing is moved into the main pool. */
	{
		char directory[768] = "", target[1024], promoted[1024];
		struct stat st;
		time_t now = time(NULL);
		int short_pool = cache_short_pool(width, height, image_one_pool());
		image_jobs_on_flash(); /* custom: read before any child process is forked */
		if (cache_directory(directory, sizeof directory))
		for (int pool = 0; pool <= short_pool; pool++) {
			long ttl = pool ? SHORT_TTL : CACHE_TTL;
			snprintf(target, sizeof target,
				 pool ? "%s/" SHORT_POOL "/%s.png" : "%s/%s.png",
				 directory, key);
			if (!lstat(target, &st) && S_ISREG(st.st_mode) &&
			    now >= st.st_mtime && now - st.st_mtime < ttl) {
				size_t size = 0;
				unsigned char *png = read_png(target, &size);
				if (png) {
					if (pool && cache_promote((long)(now - st.st_mtime))) {
						snprintf(promoted, sizeof promoted,
							 "%s/%s.png", directory, key);
						if (!rename(target, promoted))
							utimes(promoted, NULL);
					} else if (!pool && now - st.st_mtime > 86400)
						utimes(target, NULL);
					mg_printf(c,
						  "HTTP/1.1 200 OK\r\nContent-Type: "
						  "image/png\r\nContent-Length: %u\r\n"
						  "Cache-Control: private, "
						  "max-age=86400\r\n"
						  "X-SB-Image-Cache: hit\r\n"
						  "X-Content-Type-Options: nosniff\r\n"
						  "Referrer-Policy: no-referrer\r\n"
						  "Connection: close\r\n\r\n",
						  (unsigned)size);
					if (!head)
						mg_send(c, png, size);
					free(png);
					c->is_draining = 1;
					return 1;
				}
			}
		}
	}
	if (job.pid) {
		if (strcmp(key, job.key) || job.clients_count == WAITER_LIMIT) {
			image_error(c, 503);
			return 1;
		}
	} else {
        job.fallback_suppressed=0;
        for (unsigned i=0;i<16;i++) if (fallback_backoff[i].until>mg_millis() && !strcmp(fallback_backoff[i].key,key)) job.fallback_suppressed=1;
		int pipes[2];
		job.data = malloc(PNG_LIMIT + sizeof(Result));
		if (!job.data) {
			image_error(c, 503);
			return 1;
		}
		/* Large compressed originals must not occupy the Radio's ramfs.
		 * Use the existing verified extended-storage cache for private jobs. */
		char scratch[128];
		job.input_limit=512u*1024u;
		strcpy(job.directory, "/tmp/sb-svg.XXXXXX");
		/* custom: with the flash volume present the job folder is
		 * in RAM_JOB_ROOT (RAM); its download moves to the flash job
		 * folder only past RAM_INPUT_LIMIT. Switch image-jobs-on-flash:
		 * the author's flash job folder. */
		struct stat ram;
		job_spill_dir[0] = 0;
		job_spill_at = 0;
		int flash = cache_directory(scratch,sizeof scratch) &&
		    strlen(scratch)+sizeof "/job.XXXXXX" < sizeof job.directory;
		if (flash && !image_jobs_on_flash() &&
		    (!mkdir(RAM_JOB_ROOT, 0755) || errno == EEXIST) &&
		    !lstat(RAM_JOB_ROOT, &ram) && S_ISDIR(ram.st_mode)) {
			strcpy(job.directory, RAM_JOB_ROOT "/img.XXXXXX");
			job.input_limit=IMAGE_LIMIT;
			job_spill_at=RAM_INPUT_LIMIT;
		} else
		if (flash) {
			snprintf(job.directory,sizeof job.directory,"%s/job.XXXXXX",scratch);
			job.input_limit=IMAGE_LIMIT;
		}
		if (!mkdtemp(job.directory)) {
			free(job.data);
			job.data = NULL;
			image_error(c, 503);
			return 1;
		}
		/* custom: the flash folder a large download would move to:
		 * job.<the RAM folder's suffix>, made only if needed */
		if (job_spill_at)
			snprintf(job_spill_dir, sizeof job_spill_dir, "%s/job%s",
				 scratch, strrchr(job.directory, '.'));
		strcpy(job.key, key);
		if (pipe(pipes)) {
			rmdir(job.directory);
			free(job.data);
			job.data = NULL;
			image_error(c, 503);
			return 1;
		}
        struct mg_str *trace_parent=mg_http_get_header(m,"X-SB-Trace-Id");
        job.trace_parent[0]=0;
        if (trace_parent && trace_parent->len<sizeof job.trace_parent) {
            size_t n=0;
            while (n<trace_parent->len && (isalnum((unsigned char)trace_parent->buf[n]) || trace_parent->buf[n]=='-' || trace_parent->buf[n]=='_')) n++;
            if (n==trace_parent->len) { memcpy(job.trace_parent,trace_parent->buf,n);job.trace_parent[n]=0; }
        }
		job.pid = fork();
		if (!job.pid) {
			setpgid(0, 0);
			close(pipes[0]);
			/* Close inherited listeners/clients; only the private
			 * result pipe survives exec. */
			for (struct mg_connection *p = c->mgr->conns; p;
			     p = p->next)
				if (p->fd && (int)(intptr_t)p->fd != pipes[1])
					close((int)(intptr_t)p->fd);
			fcntl(pipes[1], F_SETFD, FD_CLOEXEC);
			/* custom: the child process's address space
			 * capped at 16 MiB, down from 40 MiB. A
			 * cap, not a reservation: it changes nothing for a job
			 * that fits, and stops a runaway one sooner. What the
			 * child process can map at most: the server's own mappings it
			 * is forked with (the program about 0.4 MB, the 2 MiB
			 * job.data made just above, a request body in a
			 * connection buffer up to mongoose's 3 MiB
			 * MG_MAX_RECV_SIZE, the stack), then its own: an SVG
			 * body up to SVG_LIMIT 1 MiB plus the same again in the
			 * fetch connection's buffer, and the PNG read back up
			 * to PNG_LIMIT 2 MiB: about 10 MiB, so 16 MiB leaves
			 * about 6 MiB of room. The renderer is not bound by it:
			 * it is a separate program that sets its own 32 MiB
			 * (svgpngrenderer main.c), which root may raise to. */
			struct rlimit limit = {16u * 1024u * 1024u,
					       16u * 1024u * 1024u},
				      core = {0, 0};
			if (setrlimit(RLIMIT_AS, &limit) ||
			    setrlimit(RLIMIT_CORE, &core))
				_exit(75);
			mg_log_set(0);
			worker(pipes[1],
			       &source,
			       post ? m->body.buf : NULL,
			       m->body.len,
			       (int)width,
			       (int)height);
			close(pipes[1]);
			_exit(0);
		}
		close(pipes[1]);
		if (job.pid < 0) {
			close(pipes[0]);
			job.pid = 0;
			free(job.data);
			job.data = NULL;
			rmdir(job.directory);
			image_error(c, 503);
			return 1;
		}
		setpgid(job.pid, job.pid);
		job.pipe = pipes[0];
		fcntl(job.pipe, F_SETFL, O_NONBLOCK);
		job.deadline = mg_millis() + 20000;
	}
	job.clients[job.clients_count] = c->id;
	job.head[job.clients_count++] = head;
	c->pfn_data = c;
	return 1;
}

/** Drain bounded child-process results, reap children and deliver PNGs on the main
 * loop. */
void image_render_tick(struct mg_mgr *mgr)
{
	if (!job.pid)
		return;
    unsigned live=0;
    for (unsigned i=0;i<job.clients_count;i++)
        for (struct mg_connection *c=mgr->conns;c;c=c->next)
            if (c->id==job.clients[i] && !c->is_closing) live++;
    int ended = 0, timed_out = mg_millis() >= job.deadline;
    if (!live) { kill(-job.pid,SIGKILL);ended=1; }
	for (unsigned i = 0;
	     i < 16 && job.received < PNG_LIMIT + sizeof(Result);
	     i++) {
		ssize_t n = read(
			job.pipe,
			job.data + job.received,
			PNG_LIMIT + sizeof(Result) - job.received > 16384
				? 16384
				: PNG_LIMIT + sizeof(Result) - job.received);
		if (n > 0)
			job.received += (size_t)n;
		else {
			if (!n || (errno != EAGAIN && errno != EINTR))
				ended = 1;
			break;
		}
	}
	if (timed_out) {
		fprintf(stderr, "[svg-image] worker deadline exceeded\n");
		kill(-job.pid, SIGKILL);
		ended = 1;
	}
	if (!ended)
		return;
	int status;
	if (waitpid(job.pid, &status, WNOHANG) == 0)
		return;
	Result result = {timed_out ? 504u : 503u, 0, 0, 0};
	if (!timed_out && job.received >= sizeof result) {
		memcpy(&result, job.data, sizeof result);
		if (result.size > PNG_LIMIT ||
		    job.received != sizeof result + result.size)
			result.status = 503;
	}
    if (result.fallback_failed || timed_out) {
        unsigned i=fallback_backoff_next++%16;
        snprintf(fallback_backoff[i].key,sizeof fallback_backoff[i].key,"%s",job.key);
        fallback_backoff[i].until=mg_millis()+60000;
    }
	if (result.status != 200 && !timed_out)
		fprintf(stderr,
			"[svg-image] job failed status=%u\n",
			result.status);
	for (unsigned i = 0; i < job.clients_count; i++) {
		for (struct mg_connection *c = mgr->conns; c; c = c->next) {
			if (c->id != job.clients[i] || c->is_closing)
				continue;
			if (result.status != 200)
				image_error(c, result.status);
			else {
				mg_printf(c,
					  "HTTP/1.1 200 OK\r\nContent-Type: "
					  "image/png\r\nContent-Length: %u\r\n"
					  "Cache-Control: private, "
					  "max-age=86400\r\n"
					  "X-SB-Image-Cache: "
					  "%s\r\nX-Content-Type-Options: "
					  "nosniff\r\n"
					  "Referrer-Policy: "
					  "no-referrer\r\nConnection: "
					  "close\r\n\r\n",
					  result.size,
					  result.cached ? "hit" : "miss");
				if (!job.head[i])
					mg_send(c,
						job.data + sizeof result,
						result.size);
				c->pfn_data = NULL;
				c->is_draining = 1;
			}
		}
	}
	DIR *dir = opendir(job.directory);
	struct dirent *entry;
	if (dir) {
		while ((entry = readdir(dir))) {
			char path[512];
			if (!strcmp(entry->d_name, ".") ||
			    !strcmp(entry->d_name, ".."))
				continue;
			snprintf(path,
				 sizeof path,
				 "%s/%s",
				 job.directory,
				 entry->d_name);
			unlink(path);
		}
		closedir(dir);
	}
	rmdir(job.directory);
	/* custom: a download moved to flash left its file and folder there
	 * (also when the child process was killed) */
	if (job_spill_dir[0]) {
		char path[512];
		snprintf(path, sizeof path, "%s/input.svg", job_spill_dir);
		unlink(path);
		rmdir(job_spill_dir);
		job_spill_dir[0] = 0;
	}
	close(job.pipe);
	free(job.data);
	memset(&job, 0, sizeof job);
}
