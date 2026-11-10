/* sxmrelay.c - signs in to SiriusXM with the listener's own account, reduces the channel list, and turns one channel's AES-128 HLS stream into continuous ADTS AAC */
/*
 * Stage 1 (this file): two modes, both run from a console.
 *   sxmrelay --check --ca <cacert.pem>
 *        checks that need no account: AES known answer, parsers on samples, a TLS request to the service
 *   sxmrelay --selftest --ca <cacert.pem> --key-b64 <key> --out <dir> [--channel <name|id|number>]
 *            [--bitrate 256|96|64|32] [--seconds N]
 *        asks for the sign-in at the console, then writes <dir>/channels.tsv, <dir>/sample.aac, <dir>/report.txt
 * No secret is printed or written: the report holds statuses, counts and sizes only.
 */
#include <ctype.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#ifdef _WIN32
#include <conio.h>
#else
#include <errno.h>
#include <netdb.h>
#include <sys/socket.h>
#include <termios.h>
#include <unistd.h>
#endif

#include "mbedtls/aes.h"
#include "mbedtls/base64.h"
#include "mbedtls/ctr_drbg.h"
#include "mbedtls/entropy.h"
#include "mbedtls/error.h"
#include "mbedtls/net_sockets.h"
#include "mbedtls/platform.h"
#include "mbedtls/ssl.h"
#include "mbedtls/x509_crt.h"
#include "psa/crypto.h"

#define API_HOST "player.siriusxm.com"
#define API_BASE "/rest/v2/experience/modules/"
#define LIVE_HOST "siriusxm-priprodlive.akamaized.net"
#define AGENT "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_12_6) AppleWebKit/604.5.6 (KHTML, like Gecko) Version/11.0.3 Safari/604.5.6"
#define DEVICE_INFO "\"deviceInfo\":{\"osVersion\":\"Mac\",\"platform\":\"Web\",\"sxmAppVersion\":\"3.1802.10011.0\"," \
	"\"browser\":\"Safari\",\"browserVersion\":\"11.0.3\",\"appRegion\":\"US\",\"deviceModel\":\"K2WebClient\"," \
	"\"clientDeviceId\":\"null\",\"player\":\"html5\",\"clientDeviceType\":\"web\"}"

/* the product's number, MAJOR.MINOR.BUILD, given by the build script */
#ifndef SXM_VERSION
#define SXM_VERSION "unnumbered"
#endif
/* the date of that build (YYYY-MM-DD), given by the build script; empty when there is none */
#ifndef SXM_DATE
#define SXM_DATE ""
#endif

/*
 * A TCP connection that gives up after ms milliseconds. mbedtls_net_connect waits as long as the system does (minutes
 * when a host does not answer), and a stream's thread would hold the audio that long. The name lookup itself keeps the
 * resolver's own limit. On this PC (the checks only) the library's own connect is used.
 */
#define CONNECT_MS 8000
static int net_connect_deadline(mbedtls_net_context *ctx, const char *host, const char *port, unsigned ms)
{
#ifdef _WIN32
	(void)ms;
	return mbedtls_net_connect(ctx, host, port, MBEDTLS_NET_PROTO_TCP);
#else
	struct addrinfo hints, *list, *cur;
	int ret = MBEDTLS_ERR_NET_UNKNOWN_HOST;

	memset(&hints, 0, sizeof hints);
	hints.ai_family = AF_UNSPEC;
	hints.ai_socktype = SOCK_STREAM;
	hints.ai_protocol = IPPROTO_TCP;
	if (getaddrinfo(host, port, &hints, &list))
		return MBEDTLS_ERR_NET_UNKNOWN_HOST;
	for (cur = list; cur; cur = cur->ai_next) {
		int fd = socket(cur->ai_family, cur->ai_socktype, cur->ai_protocol), err = 0, done;
		socklen_t len = sizeof err;

		if (fd < 0) {
			ret = MBEDTLS_ERR_NET_SOCKET_FAILED;
			continue;
		}
		ctx->fd = fd;
		mbedtls_net_set_nonblock(ctx);
		done = connect(fd, cur->ai_addr, cur->ai_addrlen) == 0;
		if (!done && errno == EINPROGRESS && mbedtls_net_poll(ctx, MBEDTLS_NET_POLL_WRITE, ms) > 0 &&
		    getsockopt(fd, SOL_SOCKET, SO_ERROR, &err, &len) == 0 && err == 0)
			done = 1;
		if (done) {
			mbedtls_net_set_block(ctx);
			ret = 0;
			break;
		}
		mbedtls_net_free(ctx); /* closes the socket */
		ret = MBEDTLS_ERR_NET_CONNECT_FAILED;
	}
	freeaddrinfo(list);
	return ret;
#endif
}

/* ---------------------------------------------------------------- report */

static FILE *report_file;

static void say(const char *fmt, ...)
{
	va_list ap;
	char line[1024];

	va_start(ap, fmt);
	vsnprintf(line, sizeof line, fmt, ap);
	va_end(ap);
	printf("%s\n", line);
	fflush(stdout);
	if (report_file) {
		fprintf(report_file, "%s\n", line);
		fflush(report_file);
	}
}

/* ---------------------------------------------------------------- growable buffer */

typedef struct {
	unsigned char *data;
	size_t len, cap;
} buf_t;

static int buf_add(buf_t *b, const void *p, size_t n)
{
	if (b->len + n + 1 > b->cap) {
		size_t cap = b->cap ? b->cap * 2 : 4096;
		unsigned char *d;

		while (cap < b->len + n + 1)
			cap *= 2;
		d = realloc(b->data, cap);
		if (!d)
			return -1;
		b->data = d;
		b->cap = cap;
	}
	memcpy(b->data + b->len, p, n);
	b->len += n;
	b->data[b->len] = 0;
	return 0;
}

static void buf_free(buf_t *b)
{
	free(b->data);
	memset(b, 0, sizeof *b);
}

/* ---------------------------------------------------------------- cookies */

#define MAX_COOKIES 32
static struct {
	char name[48];
	char *value;
} cookies[MAX_COOKIES];
static int cookie_count;

static void cookie_set(const char *name, size_t name_len, const char *value, size_t value_len)
{
	int i;

	if (name_len == 0 || name_len >= sizeof cookies[0].name)
		return;
	for (i = 0; i < cookie_count; i++)
		if (strlen(cookies[i].name) == name_len && !memcmp(cookies[i].name, name, name_len))
			break;
	if (i == cookie_count) {
		if (cookie_count == MAX_COOKIES)
			return;
		memcpy(cookies[i].name, name, name_len);
		cookies[i].name[name_len] = 0;
		cookies[i].value = NULL;
		cookie_count++;
	}
	free(cookies[i].value);
	cookies[i].value = malloc(value_len + 1);
	if (cookies[i].value) {
		memcpy(cookies[i].value, value, value_len);
		cookies[i].value[value_len] = 0;
	}
}

static const char *cookie_get(const char *name)
{
	int i;

	for (i = 0; i < cookie_count; i++)
		if (!strcmp(cookies[i].name, name))
			return cookies[i].value;
	return NULL;
}

static int cookie_has_prefix(const char *prefix)
{
	int i;

	for (i = 0; i < cookie_count; i++)
		if (!strncmp(cookies[i].name, prefix, strlen(prefix)))
			return 1;
	return 0;
}

static void cookie_names(char *out, size_t size)
{
	int i;

	out[0] = 0;
	for (i = 0; i < cookie_count; i++) {
		if (strlen(out) + strlen(cookies[i].name) + 3 >= size)
			break;
		if (i)
			strcat(out, ", ");
		strcat(out, cookies[i].name);
	}
}

/* ---------------------------------------------------------------- TLS and HTTP */

static mbedtls_entropy_context tls_entropy;
static mbedtls_ctr_drbg_context tls_drbg;
static mbedtls_x509_crt tls_ca;
static mbedtls_ssl_config tls_conf;
static int tls_ready;

/*
 * Where the kernel has no getrandom call (the radio's 2.6.26), Mbed TLS reads its seed from /dev/random, which
 * waits for the kernel's entropy count and on the radio waits indefinitely (seen with an entropy count of 16, the
 * relay asleep in random_read). /dev/urandom draws from the same pool without waiting.
 */
static void use_urandom(void)
{
#ifndef _WIN32
	mbedtls_platform_dev_random = "/dev/urandom";
#endif
}

static int tls_setup(const char *ca_file)
{
	int rc;

	use_urandom();
	psa_crypto_init();
	mbedtls_entropy_init(&tls_entropy);
	mbedtls_ctr_drbg_init(&tls_drbg);
	mbedtls_x509_crt_init(&tls_ca);
	mbedtls_ssl_config_init(&tls_conf);
	rc = mbedtls_ctr_drbg_seed(&tls_drbg, mbedtls_entropy_func, &tls_entropy, (const unsigned char *)"sxmrelay", 8);
	if (rc)
		return rc;
	rc = mbedtls_x509_crt_parse_file(&tls_ca, ca_file);
	if (rc < 0)
		return rc;
	rc = mbedtls_ssl_config_defaults(&tls_conf, MBEDTLS_SSL_IS_CLIENT, MBEDTLS_SSL_TRANSPORT_STREAM,
					 MBEDTLS_SSL_PRESET_DEFAULT);
	if (rc)
		return rc;
	mbedtls_ssl_conf_max_tls_version(&tls_conf, MBEDTLS_SSL_VERSION_TLS1_2);
	mbedtls_ssl_conf_authmode(&tls_conf, MBEDTLS_SSL_VERIFY_REQUIRED);
	mbedtls_ssl_conf_ca_chain(&tls_conf, &tls_ca, NULL);
	mbedtls_ssl_conf_rng(&tls_conf, mbedtls_ctr_drbg_random, &tls_drbg);
	mbedtls_ssl_conf_read_timeout(&tls_conf, 12000); /* was 30000: a stalled read held the audio for half a minute */
	tls_ready = 1;
	return 0;
}

typedef int (*body_fn)(void *ctx, const unsigned char *data, size_t len);

typedef struct {
	int status;
	long long content_length;
	int chunked;
	int encoded;
	int reused; /* the request went out on a connection kept from an earlier one */
	size_t body_bytes;
	char error[160];
} http_result;

/*
 * Measurement and experiment switches for finding F8 (the full TLS handshakes at a channel's start), both off
 * unless asked for on the command line:
 *   --timing   one log line per HTTPS request: new or kept connection, connect, handshake and whole-request times
 *   --resume   the TLS session of the last handshake with a host is offered at the next handshake with it
 * Every HTTPS request runs under net_lock, so the saved sessions need no lock of their own.
 */
static int timing_on, resume_on = 1; /* resumption is the default; --no-resume turns it off */
static long long hs_count, hs_ms; /* new connections so far and the time their handshakes took; shown in /status */
static long long now_ms(void);
static void logline(const char *fmt, ...);
static struct {
	char host[80];
	mbedtls_ssl_session session;
	int have;
} tls_saved[2];

static int saved_slot(const char *host)
{
	int i;

	for (i = 0; i < 2; i++)
		if (!strcmp(tls_saved[i].host, host))
			return i;
	for (i = 0; i < 2; i++)
		if (!tls_saved[i].host[0]) {
			snprintf(tls_saved[i].host, sizeof tls_saved[i].host, "%s", host);
			mbedtls_ssl_session_init(&tls_saved[i].session);
			return i;
		}
	return -1;
}

/*
 * A kept connection that takes the request and then says nothing would hold the audio for
 * the whole 12 s read timeout before https_ex replaced it (about 20 s without audio). The first
 * reply bytes on a kept connection now have KEPT_WAIT_MS; a new connection and the body of a reply keep the 12 s. Every
 * HTTPS request runs under net_lock, so read_limit_ms needs no lock of its own. /debug/keptwait/<ms> and /debug/silent/1
 * are for the test: the wait in force, and the next wait on a kept connection treated as silent.
 */
#define KEPT_WAIT_MS 4000
static volatile unsigned kept_wait_ms = KEPT_WAIT_MS;
static volatile int kept_silent_once;
static unsigned read_limit_ms;

static int net_recv_limited(void *ctx, unsigned char *buf, size_t len, uint32_t timeout)
{
	if (read_limit_ms) {
		if (kept_silent_once) {
			kept_silent_once = 0;
			mbedtls_net_usleep((unsigned long)read_limit_ms * 1000);
			return MBEDTLS_ERR_SSL_TIMEOUT;
		}
		if (read_limit_ms < timeout)
			timeout = read_limit_ms;
	}
	return mbedtls_net_recv_timeout(ctx, buf, len, timeout);
}

/* a connection that can be kept between requests to one host, to save the TLS handshake */
typedef struct {
	mbedtls_net_context net;
	mbedtls_ssl_context ssl;
	int open;
} tls_conn;

static void conn_close(tls_conn *c)
{
	if (c && c->open) {
		mbedtls_ssl_close_notify(&c->ssl);
		mbedtls_ssl_free(&c->ssl);
		mbedtls_net_free(&c->net);
		c->open = 0;
	}
}

static int body_to_buf(void *ctx, const unsigned char *data, size_t len)
{
	return buf_add((buf_t *)ctx, data, len);
}

static void parse_headers(char *headers, http_result *res, int store_cookies)
{
	char *line = headers, *next;

	res->status = 0;
	res->content_length = -1;
	if (!strncmp(line, "HTTP/", 5)) {
		char *sp = strchr(line, ' ');

		res->status = sp ? atoi(sp + 1) : 0;
	}
	for (; line && *line; line = next) {
		char *end = strstr(line, "\r\n");

		next = end ? end + 2 : NULL;
		if (end)
			*end = 0;
		if (!strncasecmp(line, "Content-Length:", 15))
			res->content_length = atoll(line + 15);
		else if (!strncasecmp(line, "Transfer-Encoding:", 18) && strstr(line + 18, "chunked"))
			res->chunked = 1;
		else if (!strncasecmp(line, "Content-Encoding:", 17) && !strstr(line + 17, "identity"))
			res->encoded = 1;
		else if (store_cookies && !strncasecmp(line, "Set-Cookie:", 11)) {
			char *p = line + 11, *eq, *semi;

			while (*p == ' ')
				p++;
			eq = strchr(p, '=');
			semi = strchr(p, ';');
			if (!semi)
				semi = p + strlen(p);
			if (eq && eq < semi)
				cookie_set(p, (size_t)(eq - p), eq + 1, (size_t)(semi - eq - 1));
		}
	}
}

/*
 * One HTTPS request. The body goes to `sink` as it arrives. Returns 0 when a reply was read. With `keep`, the
 * connection is taken from and left in `keep` when the reply's length was known; otherwise it is closed.
 */
#define net (c->net)
#define ssl (c->ssl)
static int https_once(const char *method, const char *host, const char *path, const char *content_type, const char *body,
		      int use_cookies, const char *extra, tls_conn *keep, body_fn sink, void *sink_ctx, http_result *res)
{
	tls_conn local, *c = keep ? keep : &local;
	int fresh = !(keep && keep->open);
	buf_t req = { 0 };
	unsigned char *io = malloc(16384);
	const size_t io_size = 16384;
	char *headers = NULL;
	size_t have = 0, header_cap = 65536, body_start = 0;
	int rc, i, done = 0;
	/* chunked decoding state */
	int cstate = 0;
	size_t cleft = 0;
	char csize[20];
	size_t csize_len = 0;
	long long left;
	char tmp[256];
	long long t_start = now_ms(), t_connect = 0, t_handshake = 0, t_headers = 0;
	int offered = 0, enough = 0; /* enough: the sink had what it needed and the rest was left unread */
	char ended[48] = "an error"; /* how the body ended, for the timing line */

	memset(res, 0, sizeof *res);
	if (!tls_ready || !io) {
		snprintf(res->error, sizeof res->error, "TLS not set up");
		free(io);
		return -1;
	}
	res->reused = !fresh;
	if (fresh) {
		c->open = 0;
		mbedtls_net_init(&net);
		mbedtls_ssl_init(&ssl);
	}

	snprintf(tmp, sizeof tmp, " HTTP/1.1\r\nHost: %s\r\nUser-Agent: ", host);
	buf_add(&req, method, strlen(method));
	buf_add(&req, " ", 1);
	buf_add(&req, path, strlen(path));
	buf_add(&req, tmp, strlen(tmp));
	buf_add(&req, AGENT, strlen(AGENT));
	/* lengths are taken with strlen: a hand-counted length here once sent a NUL byte and drew HTTP 400 */
	{
		const char *fixed = "\r\nAccept: */*\r\nAccept-Encoding: identity\r\n";
		const char *conn = keep ? "Connection: keep-alive\r\n" : "Connection: close\r\n";

		buf_add(&req, fixed, strlen(fixed));
		buf_add(&req, conn, strlen(conn));
	}
	if (extra)
		buf_add(&req, extra, strlen(extra));
	if (use_cookies && cookie_count) {
		buf_add(&req, "Cookie: ", 8);
		for (i = 0; i < cookie_count; i++) {
			if (i)
				buf_add(&req, "; ", 2);
			buf_add(&req, cookies[i].name, strlen(cookies[i].name));
			buf_add(&req, "=", 1);
			if (cookies[i].value)
				buf_add(&req, cookies[i].value, strlen(cookies[i].value));
		}
		buf_add(&req, "\r\n", 2);
	}
	if (body) {
		snprintf(tmp, sizeof tmp, "Content-Type: %s\r\nContent-Length: %u\r\n", content_type, (unsigned)strlen(body));
		buf_add(&req, tmp, strlen(tmp));
	}
	buf_add(&req, "\r\n", 2);
	if (body)
		buf_add(&req, body, strlen(body));

	if (!req.data || memchr(req.data, 0, req.len)) {
		snprintf(res->error, sizeof res->error, "the request text is malformed (a zero byte or no memory)");
		rc = -1;
		goto out;
	}
	if (fresh) {
		c->open = 1; /* from here the contexts must be freed */
		rc = net_connect_deadline(&net, host, "443", CONNECT_MS);
		t_connect = now_ms() - t_start;
		if (rc) {
			snprintf(res->error, sizeof res->error, "connect failed (-0x%04x)", (unsigned)-rc);
			goto out;
		}
		if ((rc = mbedtls_ssl_setup(&ssl, &tls_conf)) || (rc = mbedtls_ssl_set_hostname(&ssl, host))) {
			snprintf(res->error, sizeof res->error, "TLS setup failed (-0x%04x)", (unsigned)-rc);
			goto out;
		}
		mbedtls_ssl_set_bio(&ssl, &net, mbedtls_net_send, mbedtls_net_recv, net_recv_limited);
		if (resume_on) {
			int slot = saved_slot(host);

			if (slot >= 0 && tls_saved[slot].have && mbedtls_ssl_set_session(&ssl, &tls_saved[slot].session) == 0)
				offered = 1;
		}
		t_handshake = now_ms();
		while ((rc = mbedtls_ssl_handshake(&ssl)) != 0) {
			if (rc != MBEDTLS_ERR_SSL_WANT_READ && rc != MBEDTLS_ERR_SSL_WANT_WRITE) {
				char why[100];

				mbedtls_strerror(rc, why, sizeof why);
				snprintf(res->error, sizeof res->error, "TLS handshake failed (-0x%04x %s)", (unsigned)-rc, why);
				goto out;
			}
		}
		t_handshake = now_ms() - t_handshake;
		hs_count++;
		hs_ms += t_handshake;
		if (resume_on) {
			int slot = saved_slot(host);

			if (slot >= 0) {
				if (tls_saved[slot].have)
					mbedtls_ssl_session_free(&tls_saved[slot].session);
				mbedtls_ssl_session_init(&tls_saved[slot].session);
				tls_saved[slot].have = mbedtls_ssl_get_session(&ssl, &tls_saved[slot].session) == 0;
			}
		}
	}
	for (have = 0; have < req.len;) {
		rc = mbedtls_ssl_write(&ssl, req.data + have, req.len - have);
		if (rc > 0)
			have += (size_t)rc;
		else if (rc != MBEDTLS_ERR_SSL_WANT_READ && rc != MBEDTLS_ERR_SSL_WANT_WRITE) {
			snprintf(res->error, sizeof res->error, "send failed (-0x%04x)", (unsigned)-rc);
			goto out;
		}
	}

	headers = malloc(header_cap + 1);
	if (!headers) {
		rc = -1;
		goto out;
	}
	have = 0;
	read_limit_ms = fresh ? 0 : kept_wait_ms; /* until the first reply bytes on a kept connection */
	for (;;) {
		char *end;

		rc = mbedtls_ssl_read(&ssl, (unsigned char *)headers + have, header_cap - have);
		if (rc == MBEDTLS_ERR_SSL_WANT_READ || rc == MBEDTLS_ERR_SSL_WANT_WRITE)
			continue;
		if (rc <= 0) {
			snprintf(res->error, sizeof res->error, "no reply headers (-0x%04x)", (unsigned)-rc);
			rc = -1;
			goto out;
		}
		read_limit_ms = 0;
		have += (size_t)rc;
		headers[have] = 0;
		end = strstr(headers, "\r\n\r\n");
		if (end) {
			body_start = (size_t)(end + 4 - headers);
			end[2] = 0;
			break;
		}
		if (have == header_cap) {
			snprintf(res->error, sizeof res->error, "reply headers over %u bytes", (unsigned)header_cap);
			rc = -1;
			goto out;
		}
	}
	t_headers = now_ms() - t_start;
	parse_headers(headers, res, use_cookies);
	left = res->content_length;

	/* body: first what came with the headers, then the rest */
	{
		const unsigned char *p = (const unsigned char *)headers + body_start;
		size_t n = have - body_start;

		for (;;) {
			size_t k = 0;

			while (k < n && !done) {
				if (!res->chunked) {
					size_t take = n - k;

					if (left >= 0 && (long long)take > left)
						take = (size_t)left;
					int s = take && sink ? sink(sink_ctx, p + k, take) : 0;

					if (s == 2) {
						enough = done = 1;
					} else if (s) {
						snprintf(res->error, sizeof res->error, "body sink refused data");
						rc = -1;
						goto out;
					}
					res->body_bytes += take;
					k += take;
					if (left >= 0) {
						left -= (long long)take;
						if (left == 0)
							done = 1;
					}
					if (!take)
						break;
				} else if (cstate == 0) { /* size line */
					char c = (char)p[k++];

					if (c == '\n') {
						csize[csize_len] = 0;
						cleft = (size_t)strtoul(csize, NULL, 16);
						csize_len = 0;
						if (cleft == 0)
							done = 1;
						else
							cstate = 1;
					} else if (c != '\r' && csize_len < sizeof csize - 1) {
						csize[csize_len++] = c;
					}
				} else if (cstate == 1) { /* chunk data */
					size_t take = n - k < cleft ? n - k : cleft;
					int s = sink ? sink(sink_ctx, p + k, take) : 0;

					if (s == 2) {
						enough = done = 1;
					} else if (s) {
						snprintf(res->error, sizeof res->error, "body sink refused data");
						rc = -1;
						goto out;
					}
					res->body_bytes += take;
					k += take;
					cleft -= take;
					if (cleft == 0)
						cstate = 2;
				} else { /* line end after a chunk */
					if (p[k++] == '\n')
						cstate = 0;
				}
			}
			if (done) {
				snprintf(ended, sizeof ended, enough ? "the reader having enough" : res->chunked ? "its last chunk" :
					 "its length");
				break;
			}
			rc = mbedtls_ssl_read(&ssl, io, io_size);
			if (rc == MBEDTLS_ERR_SSL_WANT_READ || rc == MBEDTLS_ERR_SSL_WANT_WRITE) {
				n = 0;
				continue;
			}
			if (rc <= 0) {
				snprintf(ended, sizeof ended, rc == MBEDTLS_ERR_SSL_TIMEOUT ? "the read timeout" :
					 rc == 0 || rc == MBEDTLS_ERR_SSL_PEER_CLOSE_NOTIFY ? "the server's close" : "a read error -0x%04x",
					 (unsigned)-rc);
				if (res->chunked || left > 0) {
					snprintf(res->error, sizeof res->error, "reply cut short after %u bytes (-0x%04x)",
						 (unsigned)res->body_bytes, (unsigned)-rc);
					rc = -1;
					goto out;
				}
				break; /* length not given: the close ends the body */
			}
			p = io;
			n = (size_t)rc;
		}
	}
	rc = 0;
out:
	read_limit_ms = 0;
	if (timing_on) {
		char shown[64];
		size_t n = strcspn(path, "?"); /* the query can carry a token: only the path is logged */

		snprintf(shown, sizeof shown, "%.*s", (int)(n < 60 ? n : 60), n > 60 ? path + n - 60 : path);
		logline("timing: %s %s ...%s: connect %lld ms, handshake %lld ms%s, headers at %lld ms, whole request %lld ms, "
			"%u bytes, HTTP %d%s, ended by %s",
			fresh ? "NEW " : "kept", host, shown, t_connect, t_handshake, offered ? " (session offered)" : "",
			t_headers, now_ms() - t_start, (unsigned)res->body_bytes, res->status,
			res->chunked ? ", chunked" : res->content_length < 0 ? ", no length" : "", ended);
	}
	/* keep the connection only after a clean reply whose end was known by its length */
	if (!(keep && rc == 0 && !enough && !res->chunked && res->content_length >= 0 && c->open)) {
		if (c->open) {
			mbedtls_ssl_close_notify(&ssl);
			mbedtls_ssl_free(&ssl);
			mbedtls_net_free(&net);
			c->open = 0;
		} else if (fresh) {
			mbedtls_ssl_free(&ssl);
			mbedtls_net_free(&net);
		}
	}
	free(headers);
	free(io);
	buf_free(&req);
	return rc;
}
#undef net
#undef ssl

/* as https_once; a kept connection that had gone stale is replaced once, when nothing of the reply had arrived */
static int https_ex(const char *method, const char *host, const char *path, const char *content_type, const char *body,
		    int use_cookies, const char *extra, tls_conn *keep, body_fn sink, void *sink_ctx, http_result *res)
{
	long long t0 = now_ms();
	int rc = https_once(method, host, path, content_type, body, use_cookies, extra, keep, sink, sink_ctx, res);

	if (rc && keep && res->reused && res->status == 0 && res->body_bytes == 0) {
		long long waited = now_ms() - t0;

		rc = https_once(method, host, path, content_type, body, use_cookies, extra, keep, sink, sink_ctx, res);
		logline("kept connection gave no reply in %lld ms; replaced, the request took %lld ms in all (%s)", waited,
			now_ms() - t0, rc ? "failed" : "answered");
	}
	return rc;
}

static int https(const char *method, const char *host, const char *path, const char *content_type, const char *body,
		 int use_cookies, body_fn sink, void *sink_ctx, http_result *res)
{
	return https_ex(method, host, path, content_type, body, use_cookies, NULL, NULL, sink, sink_ctx, res);
}

/* ---------------------------------------------------------------- JSON, read as a stream */

#define JS_DEPTH 64
typedef struct js js;
typedef void (*js_value_fn)(js *p, const char *key, char type, const char *value);
typedef void (*js_end_fn)(js *p, const char *key, char type);
struct js {
	struct {
		char type;
		char key[48];
	} stack[JS_DEPTH];
	int depth;
	char pend_key[48];
	char tok[1024];
	size_t tok_len;
	int in_str, esc, uni, want_key, lit;
	unsigned ucode;
	js_value_fn on_value;
	js_end_fn on_end;
	void *ctx;
	int (*enough)(js *p); /* when set and true after a piece, the download stops there (js_sink returns 2) */
	long long fed;        /* bytes given to the parser so far */
};

static void js_tok_add(js *p, char c)
{
	if (p->tok_len < sizeof p->tok - 1)
		p->tok[p->tok_len++] = c;
}

static void js_emit(js *p, char type)
{
	const char *key = "";

	p->tok[p->tok_len] = 0;
	if (p->depth > 0)
		key = p->stack[p->depth - 1].type == '{' ? p->pend_key : p->stack[p->depth - 1].key;
	if (p->on_value)
		p->on_value(p, key, type, p->tok);
	p->pend_key[0] = 0;
	p->tok_len = 0;
}

static void js_feed(js *p, const unsigned char *d, size_t n)
{
	size_t i;

	for (i = 0; i < n; i++) {
		char c = (char)d[i];

		if (p->in_str) {
			if (p->uni) {
				unsigned v = isdigit((unsigned char)c) ? (unsigned)(c - '0') : (unsigned)((c | 32) - 'a' + 10);

				p->ucode = (p->ucode << 4) | (v & 15);
				if (--p->uni == 0) {
					unsigned u = p->ucode;

					if (u < 0x80) {
						js_tok_add(p, (char)u);
					} else if (u < 0x800) {
						js_tok_add(p, (char)(0xC0 | (u >> 6)));
						js_tok_add(p, (char)(0x80 | (u & 63)));
					} else if (u >= 0xD800 && u <= 0xDFFF) {
						js_tok_add(p, '?');
					} else {
						js_tok_add(p, (char)(0xE0 | (u >> 12)));
						js_tok_add(p, (char)(0x80 | ((u >> 6) & 63)));
						js_tok_add(p, (char)(0x80 | (u & 63)));
					}
				}
			} else if (p->esc) {
				p->esc = 0;
				if (c == 'u') {
					p->uni = 4;
					p->ucode = 0;
				} else {
					js_tok_add(p, c == 'n' ? '\n' : c == 't' ? '\t' : c == 'r' ? '\r' : c == 'b' ? ' ' :
						      c == 'f' ? ' ' : c);
				}
			} else if (c == '\\') {
				p->esc = 1;
			} else if (c == '"') {
				p->in_str = 0;
				if (p->want_key) {
					p->tok[p->tok_len] = 0;
					snprintf(p->pend_key, sizeof p->pend_key, "%s", p->tok);
					p->tok_len = 0;
					p->want_key = 0;
				} else {
					js_emit(p, 's');
				}
			} else {
				js_tok_add(p, c);
			}
			continue;
		}
		if (p->lit) {
			if (c == ',' || c == '}' || c == ']' || c == ' ' || c == '\t' || c == '\r' || c == '\n') {
				p->lit = 0;
				js_emit(p, 'n');
			} else {
				js_tok_add(p, c);
				continue;
			}
		}
		switch (c) {
		case '"':
			p->in_str = 1;
			p->tok_len = 0;
			break;
		case '{':
		case '[':
			if (p->depth < JS_DEPTH) {
				const char *key = "";

				if (p->depth > 0)
					key = p->stack[p->depth - 1].type == '{' ? p->pend_key : p->stack[p->depth - 1].key;
				p->stack[p->depth].type = c;
				snprintf(p->stack[p->depth].key, sizeof p->stack[0].key, "%s", key);
			}
			p->depth++;
			p->pend_key[0] = 0;
			p->want_key = c == '{';
			break;
		case '}':
		case ']':
			if (p->depth > 0) {
				p->depth--;
				if (p->depth < JS_DEPTH && p->on_end)
					p->on_end(p, p->stack[p->depth].key, p->stack[p->depth].type);
			}
			p->want_key = 0;
			break;
		case ',':
			p->want_key = p->depth > 0 && p->depth <= JS_DEPTH && p->stack[p->depth - 1].type == '{';
			break;
		case ':':
		case ' ':
		case '\t':
		case '\r':
		case '\n':
			break;
		default:
			p->lit = 1;
			p->tok_len = 0;
			js_tok_add(p, c);
		}
	}
}

static int js_sink(void *ctx, const unsigned char *data, size_t len)
{
	js *p = ctx;

	js_feed(p, data, len);
	p->fed += (long long)len;
	if (p->enough && p->enough(p))
		return 2; /* the reader has what it needs: https_once stops reading and closes the connection */
	return 0;
}

static const char *js_parent(js *p, int up)
{
	int i = p->depth - 1 - up;

	return i >= 0 && i < JS_DEPTH ? p->stack[i].key : "";
}

/*
 * Track markers ("cuts") of a channel, as the service's channel answer lists them (as read on the radio:
 * liveChannelData.markerLists[] with layer "cut"; each marker has time in ms since 1970, duration in seconds
 * (0 while it plays), cut.title, cut.artists[].name, cut.cutContentType "Song", "Link" or "Exp", and
 * cut.album.creativeArts[] with size and url). Only the newest MAX_CUTS are kept.
 */
#define MAX_CUTS 32
#define ART_SIZE "MEDIUM"
typedef struct {
	long long start_ms;
	long dur_ms;
	int song;
	char artist[96], title[96], art[320];
} cut_t;

typedef struct {
	cut_t item[MAX_CUTS];
	int count, seen;
	cut_t cur; /* the marker being read */
	char cur_layer[16], art_size[16], art_url[160];
	/* the channel's current show (the public list's "shows"): what is on when no song is, e.g. on a talk channel */
	char show[96], show_art[320];
	long long show_ms;
} cut_list;

/*
 * When no song plays, the show's name goes out as the title: at once on a stream that has had no song yet (a talk
 * channel, or a start inside a break), otherwise only after SHOW_AFTER_MS without one, so that the few seconds
 * between two songs do not cost the screen two more title changes.
 */
#define SHOW_AFTER_MS 30000
static int show_due(int had_song, long long no_song_for_ms)
{
	return !had_song || no_song_for_ms >= SHOW_AFTER_MS;
}

static void cut_add(cut_list *l)
{
	size_t n = strlen(l->cur.title);
	int i, oldest = 0;

	while (n && l->cur.title[n - 1] == ' ')
		l->cur.title[--n] = 0;
	l->seen++;
	if (l->count < MAX_CUTS) {
		l->item[l->count++] = l->cur;
		return;
	}
	for (i = 1; i < MAX_CUTS; i++)
		if (l->item[i].start_ms < l->item[oldest].start_ms)
			oldest = i;
	if (l->cur.start_ms > l->item[oldest].start_ms)
		l->item[oldest] = l->cur;
}

/*
 * The cut heard at a moment on the service's clock: the latest one begun by then. NULL in a gap after a cut
 * whose end is known, and for a still-open cut when the list is old (open_ok 0).
 */
static const cut_t *cut_at(const cut_list *l, long long ms, int open_ok)
{
	const cut_t *best = NULL;
	int i;

	for (i = 0; l && i < l->count; i++)
		if (l->item[i].start_ms <= ms && (!best || l->item[i].start_ms > best->start_ms))
			best = &l->item[i];
	if (!best)
		return NULL;
	if (best->dur_ms > 0 ? ms >= best->start_ms + best->dur_ms : !open_ok)
		return NULL;
	return best;
}

/* "Artist - Title" for a song, the form players split; empty for station idents and anything else */
static void cut_text(const cut_t *c, char *out, size_t size)
{
	out[0] = 0;
	if (!c || !c->song || !c->title[0])
		return;
	if (c->artist[0])
		snprintf(out, size, "%s - %s", c->artist, c->title);
	else
		snprintf(out, size, "%s", c->title);
}

/* what every reply carries: status, and the first message's code and text */
typedef struct {
	int status, code;
	char message[160];
	cut_list *cuts; /* when set, the channel answer's track markers are collected here */
	/* channel list */
	FILE *list;
	int channels;
	char ch_id[64], ch_guid[64], ch_name[160], ch_number[16];
	char ch_cats[200];   /* the channel's category names, joined by '|' */
	char first_cats[200];
	int with_cats;       /* channels that named at least one category */
	char want[160];
	char found_id[64], found_guid[64], found_name[160];
	char first_id[64], first_guid[64], first_name[160];
	/* stream entries of one channel */
	char s_name[24], s_size[24], s_url[256];
	char large_url[256];
	int stream_entries;
	long long code_at; /* the bytes read when the code was first seen (reply_coded) */
} reply;

static int same_text(const char *a, const char *b)
{
	for (; *a && *b; a++, b++)
		if (tolower((unsigned char)*a) != tolower((unsigned char)*b))
			return 0;
	return *a == *b;
}

/*
 * A category's name inside a channel of the channel list: a "name" whose holder is called "categories", with the
 * channel (an entry of "channels" under "channelListing") one to four levels further out. The exact nesting of
 * the service's answer is not on record, so both "categories":[{...}] and "categories":{"categories":[{...}]} match.
 */
static int category_name_here(js *p, const char *key)
{
	int up;

	if (strcmp(key, "name") || strcmp(js_parent(p, 0), "categories"))
		return 0;
	for (up = 1; up <= 4; up++)
		if (!strcmp(js_parent(p, up), "channels") && !strcmp(js_parent(p, up + 2), "channelListing"))
			return 1;
	return 0;
}

/* adds one category name to the channel's list, once, with '|' between names */
static void category_add(reply *r, const char *value)
{
	char name[64];
	size_t n = strlen(r->ch_cats), i, len;
	const char *at;

	for (i = 0; value[i] && i < sizeof name - 1; i++)
		name[i] = value[i] == '|' || value[i] == '\t' || value[i] == '\n' || value[i] == '\r' ? '/' : value[i];
	name[i] = 0;
	len = i;
	if (!len)
		return;
	for (at = r->ch_cats; (at = strstr(at, name)) != NULL; at += len)
		if ((at == r->ch_cats || at[-1] == '|') && (at[len] == 0 || at[len] == '|'))
			return;
	if (n + len + 2 > sizeof r->ch_cats)
		return;
	snprintf(r->ch_cats + n, sizeof r->ch_cats - n, "%s%s", n ? "|" : "", name);
}

static void reply_value(js *p, const char *key, char type, const char *value)
{
	reply *r = p->ctx;

	(void)type;
	if (category_name_here(p, key))
		category_add(r, value);
	else if (p->depth == 2 && !strcmp(key, "status") && !strcmp(js_parent(p, 0), "ModuleListResponse"))
		r->status = atoi(value);
	else if (!strcmp(js_parent(p, 1), "messages") && r->code == 0 && !strcmp(key, "code"))
		r->code = atoi(value);
	else if (!strcmp(js_parent(p, 1), "messages") && !r->message[0] && !strcmp(key, "message"))
		snprintf(r->message, sizeof r->message, "%s", value);
	else if (!strcmp(js_parent(p, 1), "channels") && !strcmp(js_parent(p, 2), "channelListing")) {
		if (!strcmp(key, "channelId"))
			snprintf(r->ch_id, sizeof r->ch_id, "%s", value);
		else if (!strcmp(key, "channelGuid"))
			snprintf(r->ch_guid, sizeof r->ch_guid, "%s", value);
		else if (!strcmp(key, "name"))
			snprintf(r->ch_name, sizeof r->ch_name, "%s", value);
		else if (!strcmp(key, "siriusChannelNumber"))
			snprintf(r->ch_number, sizeof r->ch_number, "%s", value);
	} else if (!strcmp(js_parent(p, 1), "hlsAudioInfos")) {
		if (!strcmp(key, "name"))
			snprintf(r->s_name, sizeof r->s_name, "%s", value);
		else if (!strcmp(key, "size"))
			snprintf(r->s_size, sizeof r->s_size, "%s", value);
		else if (!strcmp(key, "url"))
			snprintf(r->s_url, sizeof r->s_url, "%s", value);
	} else if (r->cuts && !strcmp(js_parent(p, 0), "markers") && !strcmp(js_parent(p, 1), "markers")) {
		cut_list *l = r->cuts; /* a marker's own fields */

		if (!strcmp(key, "layer"))
			snprintf(l->cur_layer, sizeof l->cur_layer, "%s", value);
		else if (!strcmp(key, "time"))
			l->cur.start_ms = atoll(value);
		else if (!strcmp(key, "duration"))
			l->cur.dur_ms = (long)(atof(value) * 1000.0 + 0.5);
	} else if (r->cuts && !strcmp(js_parent(p, 0), "cut") && !strcmp(js_parent(p, 1), "markers")) {
		if (!strcmp(key, "title"))
			snprintf(r->cuts->cur.title, sizeof r->cuts->cur.title, "%s", value);
		else if (!strcmp(key, "cutContentType"))
			r->cuts->cur.song = !strcmp(value, "Song");
	} else if (r->cuts && !strcmp(key, "name") && !strcmp(js_parent(p, 0), "artists") && !strcmp(js_parent(p, 2), "cut")) {
		cut_t *c = &r->cuts->cur;
		size_t n = strlen(c->artist);

		snprintf(c->artist + n, sizeof c->artist - n, "%s%s", n ? ", " : "", value);
	} else if (r->cuts && !strcmp(js_parent(p, 0), "creativeArts") && !strcmp(js_parent(p, 2), "album") &&
		   !strcmp(js_parent(p, 3), "cut")) {
		if (!strcmp(key, "size"))
			snprintf(r->cuts->art_size, sizeof r->cuts->art_size, "%s", value);
		else if (!strcmp(key, "url"))
			snprintf(r->cuts->art_url, sizeof r->cuts->art_url, "%s", value);
	}
}

static void tsv_field(FILE *f, const char *s)
{
	for (; *s; s++)
		fputc(*s == '\t' || *s == '\n' || *s == '\r' ? ' ' : *s, f);
}

static void reply_end(js *p, const char *key, char type)
{
	reply *r = p->ctx;

	if (type != '{')
		return;
	if (!strcmp(key, "channels") && !strcmp(js_parent(p, 1), "channelListing") && r->ch_id[0]) {
		r->channels++;
		r->with_cats += r->ch_cats[0] != 0;
		if (r->list) {
			tsv_field(r->list, r->ch_number);
			fputc('\t', r->list);
			tsv_field(r->list, r->ch_id);
			fputc('\t', r->list);
			tsv_field(r->list, r->ch_guid);
			fputc('\t', r->list);
			tsv_field(r->list, r->ch_name);
			fputc('\t', r->list);
			tsv_field(r->list, r->ch_cats);
			fputc('\n', r->list);
		}
		if (!r->first_id[0]) {
			snprintf(r->first_cats, sizeof r->first_cats, "%s", r->ch_cats);
			snprintf(r->first_id, sizeof r->first_id, "%s", r->ch_id);
			snprintf(r->first_guid, sizeof r->first_guid, "%s", r->ch_guid);
			snprintf(r->first_name, sizeof r->first_name, "%s", r->ch_name);
		}
		if (r->want[0] && !r->found_id[0] &&
		    (same_text(r->want, r->ch_name) || same_text(r->want, r->ch_id) || same_text(r->want, r->ch_number))) {
			snprintf(r->found_id, sizeof r->found_id, "%s", r->ch_id);
			snprintf(r->found_guid, sizeof r->found_guid, "%s", r->ch_guid);
			snprintf(r->found_name, sizeof r->found_name, "%s", r->ch_name);
		}
		r->ch_id[0] = r->ch_guid[0] = r->ch_name[0] = r->ch_number[0] = r->ch_cats[0] = 0;
	} else if (!strcmp(key, "hlsAudioInfos") && r->s_url[0]) {
		r->stream_entries++;
		if (!strcmp(r->s_size, "LARGE") && !strcmp(r->s_name, "primary"))
			snprintf(r->large_url, sizeof r->large_url, "%s", r->s_url);
		r->s_name[0] = r->s_size[0] = r->s_url[0] = 0;
	} else if (r->cuts && !strcmp(key, "creativeArts") && !strcmp(js_parent(p, 1), "album")) {
		cut_list *l = r->cuts;

		if (!strcmp(l->art_size, ART_SIZE) && !strncmp(l->art_url, "http", 4) && strlen(l->art_url) < sizeof l->cur.art)
			snprintf(l->cur.art, sizeof l->cur.art, "%s", l->art_url);
		l->art_size[0] = l->art_url[0] = 0;
	} else if (r->cuts && !strcmp(key, "markers") && !strcmp(js_parent(p, 0), "markers") &&
		   !strcmp(js_parent(p, 1), "markerLists")) {
		cut_list *l = r->cuts; /* a marker ends */

		if (!strcmp(l->cur_layer, "cut") && l->cur.start_ms > 0)
			cut_add(l);
		memset(&l->cur, 0, sizeof l->cur);
		l->cur_layer[0] = l->art_size[0] = l->art_url[0] = 0;
	}
}

static void reply_parser(js *p, reply *r)
{
	memset(p, 0, sizeof *p);
	p->on_value = reply_value;
	p->on_end = reply_end;
	p->ctx = r;
}

/* a reader that has enough once the reply's code is in (for a call whose answer is only its code and cookies) */
static int reply_coded(js *p)
{
	reply *r = p->ctx;

	if (r->code && !r->code_at)
		r->code_at = p->fed;
	return r->code != 0;
}

/* ---------------------------------------------------------------- playlists */

#define TAIL 24
/* how many segments behind the newest a stream starts, and stays */
#define STREAM_BEHIND 3
typedef struct {
	char line[512];
	size_t line_len;
	long long sequence;      /* of the next segment line */
	int target, segments, has_key, key_has_iv, aes128, discontinuities;
	int ranged;              /* only the tail was fetched: the first line is partial, sequences come from the names */
	int first_line_done;
	int name_mismatch;       /* a full playlist where a name's number differed from the counted sequence */
	struct {
		char name[200];
		long long sequence;
	} tail[TAIL];
	long long date_ms;       /* a date tag waiting for its segment line; 0 none */
	long long clock_offset;  /* date tag less the time in the segment's name, from the newest pair seen */
	int has_clock;
} media_playlist;

/* "YYYY-MM-DDThh:mm:ss.mmm+0000" (also Z, an offset with a colon, no fraction) as ms since 1970; -1 when not a date */
static long long iso_ms(const char *s)
{
	int y, mo, d, h, mi, n = 0, sign = 1, oh = 0, om = 0;
	double sec;
	long long days;
	const char *p;

	if (sscanf(s, "%4d-%2d-%2dT%2d:%2d:%lf%n", &y, &mo, &d, &h, &mi, &sec, &n) != 6 || mo < 1 || mo > 12 || d < 1 || d > 31)
		return -1;
	p = s + n;
	if (*p == '+' || *p == '-') {
		sign = *p == '-' ? -1 : 1;
		if (sscanf(p + 1, "%2d:%2d", &oh, &om) != 2 && sscanf(p + 1, "%2d%2d", &oh, &om) < 1)
			return -1;
	}
	/* days from 1970-01-01 (the civil-calendar count, years starting in March) */
	y -= mo <= 2;
	{
		long long era = (y >= 0 ? y : y - 399) / 400;
		long long yoe = y - era * 400;
		long long doy = (153 * (mo + (mo > 2 ? -3 : 9)) + 2) / 5 + d - 1;

		days = era * 146097 + yoe * 365 + yoe / 4 - yoe / 100 + doy - 719468;
	}
	return (days * 86400 + h * 3600 + mi * 60 - sign * (oh * 3600 + om * 60)) * 1000 + (long long)(sec * 1000.0 + 0.5);
}

static int name_fields(const char *name, int *ts_start, int *ts_digits, int *seq_start, int *seq_digits);
static long long name_number(const char *name, int start, int digits);

/* the sequence number written in a segment's name: the digits between the last two underscores; -1 when absent */
static long long name_sequence(const char *s)
{
	const char *last = strrchr(s, '_'), *p;
	int digits = 0;

	if (!last || last == s)
		return -1;
	for (p = last - 1; p >= s && isdigit((unsigned char)*p); p--)
		digits++;
	if (digits < 5 || p < s || *p != '_')
		return -1;
	return atoll(p + 1);
}

static void media_line(media_playlist *m, const char *s)
{
	if (!strncmp(s, "#EXT-X-MEDIA-SEQUENCE:", 22)) {
		m->sequence = atoll(s + 22);
	} else if (!strncmp(s, "#EXT-X-TARGETDURATION:", 22)) {
		m->target = atoi(s + 22);
	} else if (!strncmp(s, "#EXT-X-KEY:", 11)) {
		m->has_key = 1;
		m->aes128 = strstr(s, "METHOD=AES-128") != NULL;
		m->key_has_iv = strstr(s, "IV=") != NULL;
	} else if (!strncmp(s, "#EXT-X-DISCONTINUITY", 20) && strncmp(s, "#EXT-X-DISCONTINUITY-SEQUENCE", 29)) {
		m->discontinuities++;
	} else if (!strncmp(s, "#EXT-X-PROGRAM-DATE-TIME:", 25)) {
		m->date_ms = iso_ms(s + 25);
	} else if (s[0] && s[0] != '#') {
		int slot = m->segments % TAIL;
		long long named = name_sequence(s), seq;
		int ts = 0, tsd = 0, sq = 0, sqd = 0;

		if (m->date_ms > 0 && name_fields(s, &ts, &tsd, &sq, &sqd)) {
			m->clock_offset = m->date_ms - name_number(s, ts, tsd);
			m->has_clock = 1;
		}
		m->date_ms = 0;

		if (m->ranged) {
			if (named < 0)
				return;
			seq = named;
			m->sequence = named + 1;
		} else {
			seq = m->sequence++;
			if (named != seq)
				m->name_mismatch = 1;
		}
		snprintf(m->tail[slot].name, sizeof m->tail[slot].name, "%s", s);
		m->tail[slot].sequence = seq;
		m->segments++;
	}
}

static int media_sink(void *ctx, const unsigned char *data, size_t len)
{
	media_playlist *m = ctx;
	size_t i;

	for (i = 0; i < len; i++) {
		char c = (char)data[i];

		if (c == '\n') {
			while (m->line_len && (m->line[m->line_len - 1] == '\r' || m->line[m->line_len - 1] == ' '))
				m->line_len--;
			m->line[m->line_len] = 0;
			if (m->ranged && !m->first_line_done)
				m->first_line_done = 1; /* a tail starts mid-line: the first line is dropped */
			else
				media_line(m, m->line);
			m->line_len = 0;
		} else if (m->line_len < sizeof m->line - 1) {
			m->line[m->line_len++] = c;
		}
	}
	return 0;
}

static void media_finish(media_playlist *m)
{
	if (m->line_len) {
		m->line[m->line_len] = 0;
		media_line(m, m->line);
		m->line_len = 0;
	}
}

/* the n-th newest segment (0 = newest); NULL when not held */
static const char *media_recent(media_playlist *m, int back, long long *sequence)
{
	int index = m->segments - 1 - back;

	if (index < 0 || back >= TAIL)
		return NULL;
	*sequence = m->tail[index % TAIL].sequence;
	return m->tail[index % TAIL].name;
}

/* picks the variant whose address names the wanted bitrate, else the first; text is modified */
static int pick_variant(char *text, int bitrate, char *out, size_t size, int *count)
{
	char want[24], *line, *save = NULL, first[256] = "";

	snprintf(want, sizeof want, "_%dk_", bitrate);
	out[0] = 0;
	*count = 0;
	for (line = strtok_r(text, "\n", &save); line; line = strtok_r(NULL, "\n", &save)) {
		size_t n = strlen(line);

		while (n && (line[n - 1] == '\r' || line[n - 1] == ' '))
			line[--n] = 0;
		if (!n || line[0] == '#')
			continue;
		(*count)++;
		if (!first[0])
			snprintf(first, sizeof first, "%s", line);
		if (!out[0] && strstr(line, want))
			snprintf(out, size, "%s", line);
	}
	if (!out[0])
		snprintf(out, size, "%s", first);
	return out[0] ? 0 : -1;
}

/* ---------------------------------------------------------------- audio */

static int aes_cbc_decrypt(const unsigned char key[16], long long sequence, unsigned char *data, size_t *len)
{
	mbedtls_aes_context aes;
	unsigned char iv[16] = { 0 };
	size_t n = *len - *len % 16;
	int i, rc, pad;

	for (i = 0; i < 8; i++)
		iv[15 - i] = (unsigned char)(sequence >> (8 * i));
	if (n == 0)
		return -1;
	mbedtls_aes_init(&aes);
	rc = mbedtls_aes_setkey_dec(&aes, key, 128);
	if (!rc)
		rc = mbedtls_aes_crypt_cbc(&aes, MBEDTLS_AES_DECRYPT, n, iv, data, data);
	mbedtls_aes_free(&aes);
	if (rc)
		return rc;
	pad = data[n - 1];
	if (pad < 1 || pad > 16)
		return -2;
	for (i = 0; i < pad; i++)
		if (data[n - 1 - i] != pad)
			return -2;
	*len = n - (size_t)pad;
	return 0;
}

/* where the ADTS audio starts in a decoded segment (after a leading ID3 block); -1 when none is found */
static long adts_start(const unsigned char *d, size_t n)
{
	size_t at = 0, i;

	if (n > 10 && !memcmp(d, "ID3", 3))
		at = 10 + (((size_t)d[6] & 127) << 21 | ((size_t)d[7] & 127) << 14 | ((size_t)d[8] & 127) << 7 |
			   ((size_t)d[9] & 127)) + ((d[5] & 0x10) ? 10 : 0);
	for (i = at; i + 7 < n && i < at + 8192; i++)
		if (d[i] == 0xFF && (d[i + 1] & 0xF6) == 0xF0)
			return (long)i;
	return -1;
}

static void adts_describe(const unsigned char *d, char *out, size_t size)
{
	static const int rates[] = { 96000, 88200, 64000, 48000, 44100, 32000, 24000, 22050, 16000, 12000, 11025, 8000, 7350, 0, 0, 0 };

	snprintf(out, size, "AAC object type %d, %d Hz, %d channel(s)", ((d[2] >> 6) & 3) + 1, rates[(d[2] >> 2) & 15],
		 ((d[2] & 1) << 2) | (d[3] >> 6));
}

/* counts whole ADTS frames; returns the count, sets *clean when the frames fill the data exactly */
static int adts_frames(const unsigned char *d, size_t n, int *clean)
{
	size_t at = 0;
	int count = 0;

	while (at + 7 <= n && d[at] == 0xFF && (d[at + 1] & 0xF6) == 0xF0) {
		size_t frame = ((size_t)(d[at + 3] & 3) << 11) | ((size_t)d[at + 4] << 3) | (d[at + 5] >> 5);

		if (frame < 7 || at + frame > n)
			break;
		at += frame;
		count++;
	}
	*clean = at == n;
	return count;
}

/* ---------------------------------------------------------------- small helpers */

static void url_encode(const char *in, char *out, size_t size)
{
	static const char hex[] = "0123456789ABCDEF";
	size_t n = 0;

	for (; *in && n + 4 < size; in++) {
		unsigned char c = (unsigned char)*in;

		if (isalnum(c) || c == '-' || c == '_' || c == '.' || c == '~') {
			out[n++] = (char)c;
		} else {
			out[n++] = '%';
			out[n++] = hex[c >> 4];
			out[n++] = hex[c & 15];
		}
	}
	out[n] = 0;
}

static void url_decode(const char *in, char *out, size_t size)
{
	size_t n = 0;

	for (; *in && n + 1 < size; in++) {
		if (*in == '%' && isxdigit((unsigned char)in[1]) && isxdigit((unsigned char)in[2])) {
			char h[3] = { in[1], in[2], 0 };

			out[n++] = (char)strtol(h, NULL, 16);
			in += 2;
		} else {
			out[n++] = *in;
		}
	}
	out[n] = 0;
}

static void json_escape(const char *in, char *out, size_t size)
{
	size_t n = 0;

	for (; *in && n + 7 < size; in++) {
		unsigned char c = (unsigned char)*in;

		if (c == '"' || c == '\\') {
			out[n++] = '\\';
			out[n++] = (char)c;
		} else if (c < 0x20) {
			n += (size_t)snprintf(out + n, size - n, "\\u%04x", c);
		} else {
			out[n++] = (char)c;
		}
	}
	out[n] = 0;
}

static void read_line(const char *prompt, char *out, size_t size, int hidden)
{
	size_t n = 0;

	fputs(prompt, stdout);
	fflush(stdout);
#ifdef _WIN32
	if (hidden) {
		for (;;) {
			int c = _getch();

			if (c == '\r' || c == '\n')
				break;
			if (c == 3)
				exit(130);
			if (c == 8) {
				if (n)
					n--;
			} else if (c == 0 || c == 0xE0) {
				(void)_getch();
			} else if (n + 1 < size) {
				out[n++] = (char)c;
			}
		}
		out[n] = 0;
		fputs("\n", stdout);
		return;
	}
#else
	struct termios old, raw;
	int restore = 0;

	if (hidden && tcgetattr(0, &old) == 0) {
		raw = old;
		raw.c_lflag &= ~(tcflag_t)ECHO;
		restore = tcsetattr(0, TCSANOW, &raw) == 0;
	}
#endif
	if (!fgets(out, (int)size, stdin))
		out[0] = 0;
	n = strlen(out);
	while (n && (out[n - 1] == '\n' || out[n - 1] == '\r'))
		out[--n] = 0;
#ifndef _WIN32
	if (restore) {
		tcsetattr(0, TCSANOW, &old);
		fputs("\n", stdout);
	}
#endif
}

/* ---------------------------------------------------------------- the service's calls */

static int api(const char *method, const char *call, const char *body, reply *r, js *parser, http_result *res)
{
	char path[1024];
	int rc;

	snprintf(path, sizeof path, API_BASE "%s", call);
	rc = https(method, API_HOST, path, "application/json;charset=UTF-8", body, 1, js_sink, parser, res);
	return rc;
}

static int stream_query(char *out, size_t size)
{
	const char *ak = cookie_get("SXMAKTOKEN"), *data = cookie_get("SXMDATA");
	char token[512] = "", gup[128] = "", decoded[8192], etoken[1536], egup[384];
	const char *p;

	if (ak && (p = strchr(ak, '=')) != NULL) {
		size_t n = strcspn(p + 1, ",");

		if (n >= sizeof token)
			n = sizeof token - 1;
		memcpy(token, p + 1, n);
		token[n] = 0;
	}
	if (data) {
		url_decode(data, decoded, sizeof decoded);
		p = strstr(decoded, "\"gupId\"");
		if (p && (p = strchr(p + 7, '"')) != NULL) {
			size_t n = strcspn(p + 1, "\"");

			if (n >= sizeof gup)
				n = sizeof gup - 1;
			memcpy(gup, p + 1, n);
			gup[n] = 0;
		}
	}
	url_encode(token, etoken, sizeof etoken);
	url_encode(gup, egup, sizeof egup);
	snprintf(out, size, "?token=%s&consumer=k2&gupId=%s", etoken, egup);
	return token[0] && gup[0] ? 0 : -1;
}

static void dir_of(const char *path, char *out, size_t size)
{
	const char *slash = strrchr(path, '/');
	size_t n = slash ? (size_t)(slash - path) : 0;

	if (n >= size)
		n = size - 1;
	memcpy(out, path, n);
	out[n] = 0;
}

static int name_parts(const char *name, int *prefix_len, int *digits);
static void name_for(const char *like, int prefix_len, int digits, long long seq, char *out, size_t size);
static int name_fields(const char *name, int *ts_start, int *ts_digits, int *seq_start, int *seq_digits);
static void name_build(const char *like, int ts_start, int ts_digits, int seq_start, int seq_digits, long long ts,
		       long long seq, char *out, size_t size);
static long long name_number(const char *name, int start, int digits);

/* ---------------------------------------------------------------- --check */

static int hex_to(const char *hex, unsigned char *out)
{
	int n = 0;

	for (; hex[0] && hex[1]; hex += 2) {
		char h[3] = { hex[0], hex[1], 0 };

		out[n++] = (unsigned char)strtol(h, NULL, 16);
	}
	return n;
}

static int check_titles(void);
static int check_look_online(void);

static int run_check(const char *ca_file)
{
	int failed = 0;

	say("sxmrelay checks (no account)");

	{ /* 1. AES-128-CBC against a published answer (NIST SP 800-38A F.2.2, first block), padded form built here */
		unsigned char key[16], iv[16], plain[32], cipher[32], wrong[16];
		mbedtls_aes_context aes;
		size_t len = 32;
		long long seq = 0x0102030405060708LL;
		int i, ok;

		hex_to("2b7e151628aed2a6abf7158809cf4f3c", key);
		hex_to("6bc1bee22e409f96e93d7e117393172a", plain);
		memset(plain + 16, 16, 16); /* one full block of padding */
		memset(iv, 0, 16);
		for (i = 0; i < 8; i++)
			iv[15 - i] = (unsigned char)(seq >> (8 * i));
		mbedtls_aes_init(&aes);
		mbedtls_aes_setkey_enc(&aes, key, 128);
		mbedtls_aes_crypt_cbc(&aes, MBEDTLS_AES_ENCRYPT, 32, iv, plain, cipher);
		ok = aes_cbc_decrypt(key, seq, cipher, &len) == 0 && len == 16 && !memcmp(cipher, plain, 16);
		/* the library itself against the published vector */
		hex_to("000102030405060708090a0b0c0d0e0f", iv);
		hex_to("7649abac8119b246cee98e9b12e9197d", cipher);
		mbedtls_aes_setkey_dec(&aes, key, 128);
		mbedtls_aes_crypt_cbc(&aes, MBEDTLS_AES_DECRYPT, 16, iv, cipher, wrong);
		ok = ok && !memcmp(wrong, plain, 16);
		/* a wrong key must not pass */
		key[0] ^= 1;
		hex_to("000102030405060708090a0b0c0d0e0f", iv);
		hex_to("7649abac8119b246cee98e9b12e9197d", cipher);
		mbedtls_aes_setkey_dec(&aes, key, 128);
		mbedtls_aes_crypt_cbc(&aes, MBEDTLS_AES_DECRYPT, 16, iv, cipher, wrong);
		ok = ok && memcmp(wrong, plain, 16) != 0;
		mbedtls_aes_free(&aes);
		say("  1. AES-128-CBC known answer, sequence-number IV, padding; wrong key caught: %s", ok ? "PASS" : "FAIL");
		failed += !ok;
	}
	{ /* 2. media playlist read in odd-sized pieces, only the tail kept */
		static const char sample[] = "#EXTM3U\r\n#EXT-X-VERSION:1\r\n#EXT-X-TARGETDURATION:10\r\n"
			"#EXT-X-MEDIA-SEQUENCE:500\r\n#EXT-X-KEY:METHOD=AES-128,URI=\"key/1\"\r\n";
		media_playlist m;
		char text[4096];
		long long seq = 0;
		const char *name;
		size_t at, n;
		int i, ok;

		memset(&m, 0, sizeof m);
		n = (size_t)snprintf(text, sizeof text, "%s", sample);
		for (i = 0; i < 40; i++)
			n += (size_t)snprintf(text + n, sizeof text - n, "#EXTINF:10,\r\nseg_%05d_v3.aac\r\n", 500 + i);
		for (at = 0; at < n; at += 7)
			media_sink(&m, (const unsigned char *)text + at, n - at < 7 ? n - at : 7);
		media_finish(&m);
		name = media_recent(&m, 0, &seq);
		ok = m.segments == 40 && m.target == 10 && m.aes128 && !m.key_has_iv && name && !strcmp(name, "seg_00539_v3.aac") &&
		     seq == 539;
		name = media_recent(&m, 5, &seq);
		ok = ok && name && !strcmp(name, "seg_00534_v3.aac") && seq == 534 && media_recent(&m, TAIL, &seq) == NULL;
		ok = ok && !m.name_mismatch;
		say("  2. Media playlist tail (40 segments in 7-byte pieces): %s", ok ? "PASS" : "FAIL");
		failed += !ok;
		/* 2b. only the end of that playlist, cut mid-line: sequences must come from the names */
		memset(&m, 0, sizeof m);
		m.ranged = 1;
		at = n - 205; /* lands inside a line */
		media_sink(&m, (const unsigned char *)text + at, n - at);
		media_finish(&m);
		name = media_recent(&m, 0, &seq);
		ok = m.segments >= 5 && m.segments <= 8 && name && !strcmp(name, "seg_00539_v3.aac") && seq == 539;
		name = media_recent(&m, 3, &seq);
		ok = ok && name && seq == 536 && name_sequence("9319_256k_1_111045866074_00413606_v3.aac") == 413606 &&
		     name_sequence("plainname.aac") == -1;
		say("  2b. Playlist tail cut mid-line, sequences taken from the names (%d segments): %s", m.segments,
		    ok ? "PASS" : "FAIL");
		failed += !ok;
	}
	{ /* 3. channel list reduced from a nested sample; stream entries; status and message */
		static const char sample[] = "{\"ModuleListResponse\":{\"messages\":[{\"code\":100,\"message\":\"Successful\"}],"
			"\"status\":1,\"moduleList\":{\"modules\":[{\"moduleResponse\":{\"contentData\":{\"channelListing\":{"
			"\"channels\":[{\"channelId\":\"abc\",\"name\":\"Caf\\u00e9 \\\"One\\\"\",\"categories\":{\"categories\":["
			"{\"name\":\"Rock\",\"channels\":[1,2]},{\"name\":\"Pop|Hits\"},{\"name\":\"Rock\"}]},"
			"\"images\":{\"images\":[{\"name\":\"logo\",\"url\":\"x\"}]},"
			"\"channelGuid\":\"g-1\",\"siriusChannelNumber\":\"12\"},{\"channelId\":\"9319\",\"channelGuid\":\"g-2\","
			"\"siriusChannelNumber\":942,\"name\":\"Second\\tTab\"}]}},\"liveChannelData\":{\"hlsAudioInfos\":["
			"{\"name\":\"primary\",\"size\":\"SMALL\",\"url\":\"%Live_Primary_HLS%/a/s.m3u8\"},"
			"{\"name\":\"primary\",\"size\":\"LARGE\",\"url\":\"%Live_Primary_HLS%/a/l.m3u8\"},"
			"{\"name\":\"secondary\",\"size\":\"LARGE\",\"url\":\"%Live_Secondary_HLS%/a/l.m3u8\"}]}}}]}}}";
		reply r;
		js p;
		size_t at, n = strlen(sample);
		int ok;

		memset(&r, 0, sizeof r);
		snprintf(r.want, sizeof r.want, "942");
		reply_parser(&p, &r);
		for (at = 0; at < n; at += 5)
			js_feed(&p, (const unsigned char *)sample + at, n - at < 5 ? n - at : 5);
		ok = r.status == 1 && r.code == 100 && !strcmp(r.message, "Successful") && r.channels == 2 &&
		     !strcmp(r.first_id, "abc") && !strcmp(r.first_name, "Caf\xc3\xa9 \"One\"") && !strcmp(r.found_id, "9319") &&
		     !strcmp(r.found_guid, "g-2") && r.stream_entries == 3 && !strcmp(r.large_url, "%Live_Primary_HLS%/a/l.m3u8") &&
		     p.depth == 0 && !strcmp(r.first_cats, "Rock|Pop/Hits") && r.with_cats == 1;
		say("  3. Channel list, categories (one of two channels, a repeat dropped) and stream entries from a nested "
		    "sample in 5-byte pieces: %s", ok ? "PASS" : "FAIL");
		failed += !ok;
	}
	{ /* 4. audio start after a tag block; frame counting; a broken frame caught */
		unsigned char seg[10 + 63 + 3 * 9];
		int clean = 0, ok, i;
		long at;

		memset(seg, 0, sizeof seg);
		memcpy(seg, "ID3\x04\x00\x00\x00\x00\x00\x3f", 10); /* 63 bytes of tag */
		for (i = 0; i < 3; i++) {
			unsigned char *f = seg + 73 + i * 9;

			f[0] = 0xFF; f[1] = 0xF1; f[2] = 0x50; f[3] = 0x80; f[4] = 0x01; f[5] = 0x20; f[6] = 0xFC;
		}
		at = adts_start(seg, sizeof seg);
		ok = at == 73 && adts_frames(seg + at, sizeof seg - (size_t)at, &clean) == 3 && clean;
		seg[73 + 9] = 0; /* break the second frame's sync */
		ok = ok && adts_frames(seg + 73, sizeof seg - 73, &clean) == 1 && !clean;
		say("  4. Audio start after a 73-byte tag, 3 frames counted, a broken frame caught: %s", ok ? "PASS" : "FAIL");
		failed += !ok;
	}
	{ /* 4b. the random source seeds without waiting, and gives different bytes each time */
		mbedtls_entropy_context e;
		mbedtls_ctr_drbg_context d;
		unsigned char a[32], b[32];
		time_t t0 = time(NULL);
		int ok;

		use_urandom();
		mbedtls_entropy_init(&e);
		mbedtls_ctr_drbg_init(&d);
		ok = mbedtls_ctr_drbg_seed(&d, mbedtls_entropy_func, &e, (const unsigned char *)"check", 5) == 0 &&
		     mbedtls_ctr_drbg_random(&d, a, sizeof a) == 0 && mbedtls_ctr_drbg_random(&d, b, sizeof b) == 0 &&
		     memcmp(a, b, sizeof a) != 0 && time(NULL) - t0 < 5;
		mbedtls_ctr_drbg_free(&d);
		mbedtls_entropy_free(&e);
		say("  4b. Random source seeds in %ld s and gives fresh bytes: %s", (long)(time(NULL) - t0), ok ? "PASS" : "FAIL");
		failed += !ok;
	}
	{ /* 4c. the next segment's name built from a known one; a name without digits refused */
		static const char known[] = "9319_256k_1_111045866074_00413606_v3.aac";
		char next[200];
		int prefix_len = 0, digits = 0, ok;

		ok = name_parts(known, &prefix_len, &digits) && digits == 8;
		name_for(known, prefix_len, digits, 413607, next, sizeof next);
		ok = ok && !strcmp(next, "9319_256k_1_111045866074_00413607_v3.aac");
		name_for(known, prefix_len, digits, 100000000LL, next, sizeof next); /* a ninth digit must not be cut */
		ok = ok && !strcmp(next, "9319_256k_1_111045866074_100000000_v3.aac") && !name_parts("plainname.aac", &prefix_len, &digits);
		say("  4c. Next segment name built from a known one; a name without digits refused: %s", ok ? "PASS" : "FAIL");
		failed += !ok;
	}
	{ /* 4d. two real consecutive names: time and sequence found, each built from the other */
		static const char a[] = "classicvinyl_64k_1_111069389433_00416332_v3.aac";
		static const char b[] = "classicvinyl_64k_1_111069399185_00416333_v3.aac";
		char out[200];
		int ts = 0, tsd = 0, sq = 0, sqd = 0, ok;

		ok = name_fields(b, &ts, &tsd, &sq, &sqd) && tsd == 12 && sqd == 8 && name_number(b, ts, tsd) == 111069399185LL &&
		     name_number(b, sq, sqd) == 416333 && name_number(b, ts, tsd) - name_number(a, ts, tsd) == 9752;
		name_build(b, ts, tsd, sq, sqd, 111069389433LL, 416332, out, sizeof out);
		ok = ok && !strcmp(out, a);
		name_build(a, ts, tsd, sq, sqd, 111069399185LL, 416333, out, sizeof out);
		ok = ok && !strcmp(out, b) && !name_fields("seg_00539_v3.aac", &ts, &tsd, &sq, &sqd);
		say("  4d. Time and sequence found in two real names, each rebuilt from the other; a one-number name refused: %s",
		    ok ? "PASS" : "FAIL");
		failed += !ok;
	}
	failed += check_titles();
	if (!ca_file) {
		say("  5. and 6. (the service over TLS; a wrong host name refused): SKIPPED, no CA file given");
		say(failed ? "CHECKS FAILED: %d" : "CHECKS 1 TO 4 PASSED; 5 AND 6 NOT RUN%.0d", failed);
		return failed ? failed : -1;
	}
	{ /* 5. the service, over TLS with the certificate checked */
		http_result res;
		reply r;
		js p;
		int rc, ok;

		rc = tls_setup(ca_file);
		if (rc) {
			say("  5. TLS set-up with %s: FAIL (-0x%04x)", ca_file, (unsigned)-rc);
			return failed + 1;
		}
		memset(&r, 0, sizeof r);
		reply_parser(&p, &r);
		rc = api("POST", "resume?OAtrial=false",
			 "{\"moduleList\":{\"modules\":[{\"moduleRequest\":{\"resultTemplate\":\"web\"," DEVICE_INFO "}}]}}", &r, &p,
			 &res);
		ok = rc == 0 && res.status == 200 && r.code == 201;
		say("  5. Service over TLS (certificate checked): HTTP %d, code %d \"%s\"%s%s: %s", res.status, r.code, r.message,
		    res.error[0] ? "; " : "", res.error, ok ? "PASS" : "FAIL");
		failed += !ok;
		/* a wrong host name on the same server must be refused by the certificate check */
		{
			mbedtls_net_context net;
			mbedtls_ssl_context ssl;

			mbedtls_net_init(&net);
			mbedtls_ssl_init(&ssl);
			rc = mbedtls_net_connect(&net, API_HOST, "443", MBEDTLS_NET_PROTO_TCP);
			if (!rc)
				rc = mbedtls_ssl_setup(&ssl, &tls_conf);
			if (!rc)
				rc = mbedtls_ssl_set_hostname(&ssl, "wrong.example.org");
			if (!rc) {
				mbedtls_ssl_set_bio(&ssl, &net, mbedtls_net_send, mbedtls_net_recv, mbedtls_net_recv_timeout);
				while ((rc = mbedtls_ssl_handshake(&ssl)) == MBEDTLS_ERR_SSL_WANT_READ ||
				       rc == MBEDTLS_ERR_SSL_WANT_WRITE)
					;
				ok = rc != 0;
			} else {
				ok = 0;
			}
			mbedtls_ssl_free(&ssl);
			mbedtls_net_free(&net);
			say("  6. A wrong host name is refused by the certificate check: %s", ok ? "PASS" : "FAIL");
			failed += !ok;
		}
	}
	failed += check_look_online();
	say(failed ? "CHECKS FAILED: %d" : "CHECKS PASSED (7 of 7)%.0d", failed);
	return failed;
}

/* ---------------------------------------------------------------- --selftest */

static int run_selftest(const char *ca_file, const char *key_b64, const char *out_dir, const char *channel, int bitrate,
			int seconds)
{
	static char user[200], pass[200], euser[420], epass[420], body[2048], path[2048], query[2048];
	unsigned char key[32];
	size_t key_len = 0;
	char file[600], names[600], variant[256], master_path[512], variant_path[768], base[768];
	http_result res;
	reply r;
	js p;
	buf_t text = { 0 };
	media_playlist m;
	FILE *audio;
	int rc, i, count, wanted, written = 0, total_frames = 0;
	size_t audio_bytes = 0;
	time_t t0;

	snprintf(file, sizeof file, "%s/report.txt", out_dir);
	report_file = fopen(file, "w");
	say("sxmrelay self-test");
	if (mbedtls_base64_decode(key, sizeof key, &key_len, (const unsigned char *)key_b64, strlen(key_b64)) || key_len != 16) {
		say("RESULT the stream key given is not 16 bytes.");
		return 2;
	}
	rc = tls_setup(ca_file);
	if (rc) {
		say("RESULT TLS set-up failed with %s (-0x%04x).", ca_file, (unsigned)-rc);
		return 2;
	}
	read_line("SiriusXM username or e-mail: ", user, sizeof user, 0);
	read_line("SiriusXM password (not shown, not stored): ", pass, sizeof pass, 1);
	json_escape(user, euser, sizeof euser);
	json_escape(pass, epass, sizeof epass);

	say("");
	say("Step 1. Sign-in");
	snprintf(body, sizeof body,
		 "{\"moduleList\":{\"modules\":[{\"moduleRequest\":{\"resultTemplate\":\"web\"," DEVICE_INFO
		 ",\"standardAuth\":{\"username\":\"%s\",\"password\":\"%s\"}}}]}}", euser, epass);
	memset(&r, 0, sizeof r);
	reply_parser(&p, &r);
	t0 = time(NULL);
	rc = api("POST", "modify/authentication", body, &r, &p, &res);
	memset(body, 0, sizeof body);
	memset(pass, 0, sizeof pass);
	memset(epass, 0, sizeof epass);
	say("  HTTP %d, status %d, code %d \"%s\", %u bytes, %ld s%s%s", res.status, r.status, r.code, r.message,
	    (unsigned)res.body_bytes, (long)(time(NULL) - t0), res.error[0] ? "; " : "", res.error);
	cookie_names(names, sizeof names);
	say("  cookies: %s", names);
	if (rc || r.status != 1 || r.code != 100 || !cookie_has_prefix("SXMAUTH")) {
		say("RESULT sign-in failed.");
		return 3;
	}

	say("");
	say("Step 2. Session");
	memset(&r, 0, sizeof r);
	reply_parser(&p, &r);
	rc = api("POST", "resume?OAtrial=false",
		 "{\"moduleList\":{\"modules\":[{\"moduleRequest\":{\"resultTemplate\":\"web\"," DEVICE_INFO "}}]}}", &r, &p, &res);
	say("  HTTP %d, status %d, code %d \"%s\"%s%s", res.status, r.status, r.code, r.message, res.error[0] ? "; " : "",
	    res.error);
	if (rc || r.code != 100) {
		say("RESULT the session call failed.");
		return 4;
	}

	say("");
	say("Step 3. Channel list");
	memset(&r, 0, sizeof r);
	reply_parser(&p, &r);
	snprintf(r.want, sizeof r.want, "%s", channel ? channel : "");
	snprintf(file, sizeof file, "%s/channels.tsv", out_dir);
	r.list = fopen(file, "w");
	t0 = time(NULL);
	rc = api("POST", "get",
		 "{\"moduleList\":{\"modules\":[{\"moduleArea\":\"Discovery\",\"moduleType\":\"ChannelListing\","
		 "\"moduleRequest\":{\"consumeRequests\":[],\"resultTemplate\":\"responsive\",\"alerts\":[],\"profileInfos\":[]}}]}}",
		 &r, &p, &res);
	if (r.list) {
		long size = ftell(r.list);

		fclose(r.list);
		r.list = NULL;
		say("  HTTP %d, code %d, reply %u bytes%s in %ld s -> %d channels, compact list %ld bytes", res.status, r.code,
		    (unsigned)res.body_bytes, res.encoded ? " (compressed: not readable)" : "", (long)(time(NULL) - t0),
		    r.channels, size);
	}
	if (res.error[0])
		say("  %s", res.error);
	if (rc || r.channels == 0) {
		say("RESULT no channel list.");
		return 5;
	}
	if (channel && !r.found_id[0])
		say("  channel \"%s\" not found; using the first listed", channel);
	{
		const char *id = r.found_id[0] ? r.found_id : r.first_id;
		const char *guid = r.found_id[0] ? r.found_guid : r.first_guid;
		const char *name = r.found_id[0] ? r.found_name : r.first_name;
		char eid[200], eguid[200], stamp[40];
		time_t now = time(NULL);
		struct tm *g = gmtime(&now);

		say("");
		say("Step 4. Channel: %s (%s)", name, id);
		url_encode(id, eid, sizeof eid);
		url_encode(guid, eguid, sizeof eguid);
		strftime(stamp, sizeof stamp, "%Y-%m-%dT%H%%3A%M%%3A%S.000Z", g);
		snprintf(path, sizeof path,
			 "tune/now-playing-live?assetGUID=%s&ccRequestType=AUDIO_VIDEO&channelId=%s&hls_output_mode=custom"
			 "&marker_mode=all_separate_cue_points&result-template=web&time=%lld000&timestamp=%s",
			 eguid, eid, (long long)now, stamp);
	}
	memset(&r, 0, sizeof r);
	reply_parser(&p, &r);
	rc = api("GET", path, NULL, &r, &p, &res);
	say("  HTTP %d, code %d \"%s\", %u bytes, %d stream entries%s%s", res.status, r.code, r.message,
	    (unsigned)res.body_bytes, r.stream_entries, res.error[0] ? "; " : "", res.error);
	if (rc || !r.large_url[0]) {
		say("RESULT no stream entry for the channel.");
		return 6;
	}

	say("");
	say("Step 5. Playlists");
	if (stream_query(query, sizeof query)) {
		cookie_names(names, sizeof names);
		say("  stream token or listener id missing; cookies: %s", names);
		say("RESULT cannot ask for the stream.");
		return 7;
	}
	{
		const char *slash = strchr(r.large_url, '/');

		snprintf(master_path, sizeof master_path, "%s", slash ? slash : "/");
	}
	snprintf(path, sizeof path, "%s%s", master_path, query);
	rc = https("GET", LIVE_HOST, path, NULL, NULL, 0, body_to_buf, &text, &res);
	say("  master playlist: HTTP %d, %u bytes%s%s", res.status, (unsigned)res.body_bytes, res.error[0] ? "; " : "", res.error);
	if (rc || res.status != 200 || !text.data || pick_variant((char *)text.data, bitrate, variant, sizeof variant, &count)) {
		say("RESULT no variant in the master playlist.");
		return 8;
	}
	say("  variants: %d; chosen for %dk: %s", count, bitrate, variant);
	buf_free(&text);
	dir_of(master_path, base, sizeof base);
	snprintf(variant_path, sizeof variant_path, "%s/%s", base, variant);
	dir_of(variant_path, base, sizeof base);

	snprintf(file, sizeof file, "%s/sample.aac", out_dir);
	audio = fopen(file, "wb");
	if (!audio) {
		say("RESULT cannot write %s.", file);
		return 9;
	}
	memset(&m, 0, sizeof m);
	snprintf(path, sizeof path, "%s%s", variant_path, query);
	t0 = time(NULL);
	rc = https("GET", LIVE_HOST, path, NULL, NULL, 0, media_sink, &m, &res);
	media_finish(&m);
	say("  media playlist: HTTP %d, %u bytes in %ld s; %d segments of %d s; AES-128 %s; IV given %s; discontinuities %d%s%s",
	    res.status, (unsigned)res.body_bytes, (long)(time(NULL) - t0), m.segments, m.target, m.aes128 ? "yes" : "no",
	    m.key_has_iv ? "yes" : "no", m.discontinuities, res.error[0] ? "; " : "", res.error);
	if (rc || res.status != 200 || m.segments == 0) {
		fclose(audio);
		say("RESULT no segments in the media playlist.");
		return 10;
	}
	if (!m.aes128 || m.key_has_iv)
		say("  note: the protection differs from what this program expects");

	say("");
	say("Step 6. Segments");
	wanted = (seconds + (m.target ? m.target : 10) - 1) / (m.target ? m.target : 10);
	if (wanted > TAIL)
		wanted = TAIL;
	if (wanted > m.segments)
		wanted = m.segments;
	for (i = wanted - 1; i >= 0; i--) {
		long long seq = 0;
		const char *name = media_recent(&m, i, &seq);
		buf_t seg = { 0 };
		size_t len;
		long at;
		int frames, clean = 0;
		char what[80] = "";

		snprintf(path, sizeof path, "%s/%s%s", base, name, query);
		t0 = time(NULL);
		rc = https("GET", LIVE_HOST, path, NULL, NULL, 0, body_to_buf, &seg, &res);
		if (rc || res.status != 200 || !seg.data) {
			say("  segment %lld: HTTP %d %s", seq, res.status, res.error);
			buf_free(&seg);
			continue;
		}
		len = seg.len;
		rc = aes_cbc_decrypt(key, seq, seg.data, &len);
		at = rc ? -1 : adts_start(seg.data, len);
		if (at < 0) {
			say("  segment %lld: %u bytes fetched, not decoded to audio (%d)", seq, (unsigned)seg.len, rc);
			buf_free(&seg);
			continue;
		}
		frames = adts_frames(seg.data + at, len - (size_t)at, &clean);
		adts_describe(seg.data + at, what, sizeof what);
		fwrite(seg.data + at, 1, len - (size_t)at, audio);
		audio_bytes += len - (size_t)at;
		total_frames += frames;
		written++;
		say("  segment %lld: %u bytes in %ld s, audio from byte %ld, %d frames%s; %s", seq, (unsigned)seg.len,
		    (long)(time(NULL) - t0), at, frames, clean ? "" : " (trailing bytes after the last whole frame)", what);
		buf_free(&seg);
	}
	fclose(audio);
	say("");
	say("  audio written: %u bytes, %d frames, from %d of %d segments -> sample.aac", (unsigned)audio_bytes, total_frames,
	    written, wanted);
	say(written == wanted && written > 0 ? "RESULT self-test complete." : "RESULT self-test incomplete.");
	return written == wanted && written > 0 ? 0 : 11;
}

/* ---------------------------------------------------------------- --serve */

#include <pthread.h>

static pthread_mutex_t net_lock = PTHREAD_MUTEX_INITIALIZER;   /* one HTTPS request at a time; guards the cookies too */
static pthread_mutex_t state_lock = PTHREAD_MUTEX_INITIALIZER; /* the status fields below */
static char acct_user[200], acct_pass[200];
static char state_dir[400];
static unsigned char stream_key[16];
static int serve_bitrate = 64;
static volatile int stream_generation;
static char st_channel[200], st_error[200];
static long long st_segments, st_bytes;
static int st_signins, st_retunes, st_channels;
static long long st_playlist_bytes, st_tail_bytes, st_tail_reads, st_requests, st_reused, st_predicted, st_misses;
static long long st_playlist_reads;
static char st_name_prev[200], st_name_last[200], st_by_name[80], st_resync[400];
static const char *st_account = "none"; /* none: no sign-in given; untried; ok; refused: the service said no; unreachable */
static mbedtls_net_context serve_listener;
static char **serve_argv;
static time_t st_started, st_last_segment;

/* what is playing: the kept track markers of one channel, and what the stream last announced */
static pthread_mutex_t np_lock = PTHREAD_MUTEX_INITIALIZER;
static cut_list *np_cuts;
static char np_channel[160];
static time_t np_fetched;
static long long np_reads, np_bytes, np_failures;
static char np_title[200], np_art[320], np_clock_from[16];
static long long np_clock_offset, np_heard_ms;
static long np_held_ms, np_listed_late = -1;
/* for measurements on the radio: a title given by hand, and the list reads switched off */
static char test_title[200];
static volatile int test_title_on, test_look_off;

static void logline(const char *fmt, ...);

#define LOG_MAX 200000
static void logline(const char *fmt, ...)
{
	va_list ap;
	char line[600], stamp[32];
	time_t now = time(NULL);

	va_start(ap, fmt);
	vsnprintf(line, sizeof line, fmt, ap);
	va_end(ap);
	strftime(stamp, sizeof stamp, "%H:%M:%S", localtime(&now));
	fprintf(stderr, "%s sxmrelay: %s\n", stamp, line);
	fflush(stderr);
#ifndef _WIN32
	{
		/*
		 * On the radio the log is a file in memory (/tmp), opened for appending by the line that starts the
		 * relay. It is emptied when it passes LOG_MAX bytes, so days of play cannot fill the memory.
		 */
		static long written;

		written += (long)strlen(line) + 20;
		if (written > LOG_MAX) {
			written = 0;
			if (ftruncate(2, 0) == 0)
				fprintf(stderr, "%s sxmrelay: version " SXM_VERSION ": the log was emptied at %d bytes\n", stamp, LOG_MAX);
			fflush(stderr);
		}
	}
#endif
}

static void set_error(const char *fmt, ...)
{
	va_list ap;

	pthread_mutex_lock(&state_lock);
	va_start(ap, fmt);
	vsnprintf(st_error, sizeof st_error, fmt, ap);
	va_end(ap);
	pthread_mutex_unlock(&state_lock);
	if (st_error[0])
		logline("%s", st_error);
}

#define SESSION_BODY "{\"moduleList\":{\"modules\":[{\"moduleRequest\":{\"resultTemplate\":\"web\"," DEVICE_INFO "}}]}}"

/*
 * A session lives about 30 minutes from its sign-in: measured on the radio, eleven sessions in a row
 * were refused (code 208, Invalid Session-NoSession) 30 min 12 s to 30 min 20 s after their sign-in. A stream
 * renews it at 25 minutes, just after a segment has gone out, when the radio holds the most audio (about 19 s);
 * waiting for the refusal left the radio without audio for 8 to 18 s every half hour. Written under net_lock.
 */
#define RENEW_AFTER_S (25 * 60)
static time_t session_opened, renew_next;
static int renew_after_s = RENEW_AFTER_S;
/*
 * A renewal takes 11 to 13 s on the radio, longer than a segment (9.75 s), so the segment after it
 * goes out late. Split, the login goes after one segment and the session call after the next, each inside a
 * segment's wait. renew_stage: 0 none begun, 1 logged in, the session call still to come. The
 * session call alone takes 9.8 to 12.7 s during play, so the split gains only the login's second; it is off by
 * default, and /debug/split/1 turns it on.
 */
static int renew_split = 0, renew_stage;
static long long now_ms(void);

/* the first half of a sign-in: the login; the caller holds net_lock */
static int sign_in_login(void)
{
	static char euser[420], epass[420], body[2048];
	http_result res;
	reply r;
	js p;
	int rc;
	long long t0 = now_ms();

	if (!acct_user[0] || !acct_pass[0]) {
		set_error("no sign-in has been given to the relay");
		return -1;
	}
	json_escape(acct_user, euser, sizeof euser);
	json_escape(acct_pass, epass, sizeof epass);
	snprintf(body, sizeof body,
		 "{\"moduleList\":{\"modules\":[{\"moduleRequest\":{\"resultTemplate\":\"web\"," DEVICE_INFO
		 ",\"standardAuth\":{\"username\":\"%s\",\"password\":\"%s\"}}}]}}", euser, epass);
	memset(&r, 0, sizeof r);
	reply_parser(&p, &r);
	rc = api("POST", "modify/authentication", body, &r, &p, &res);
	memset(body, 0, sizeof body);
	memset(epass, 0, sizeof epass);
	if (rc || r.status != 1 || r.code != 100 || !cookie_has_prefix("SXMAUTH")) {
		/* the service answered and said no, or it could not be reached at all: the applet treats these differently */
		st_account = (!rc && res.status == 200 && r.status != 1) ? "refused" : "unreachable";
		set_error("sign-in %s: HTTP %d, code %d %s %s", st_account, res.status, r.code, r.message, res.error);
		return -1;
	}
	st_account = "ok";
	logline("login: %lld ms", now_ms() - t0);
	return 0;
}

/* the second half: the session call, after a login; the caller holds net_lock */
static int sign_in_session(void)
{
	http_result res;
	reply r;
	js p;
	int rc;
	long long t0 = now_ms();

	memset(&r, 0, sizeof r);
	reply_parser(&p, &r);
	/*
	 * Only the reply's code and its cookies (in the headers) are used. With a channel tuned, the reply carries the
	 * channel's program data too, about 1.56 MB that took 10 to 11 s to read during play (measured
	 * against 3.5 KB in 0.3 s with nothing tuned); so the reading stops once the code is in.
	 */
	p.enough = reply_coded;
	rc = api("POST", "resume?OAtrial=false", SESSION_BODY, &r, &p, &res);
	if (rc || r.code != 100) {
		set_error("session refused: HTTP %d, code %d %s %s", res.status, r.code, r.message, res.error);
		return -1;
	}
	logline("session call read %lld bytes, the code at byte %lld", p.fed, r.code_at);
	session_opened = time(NULL);
	renew_next = 0;
	renew_stage = 0;
	pthread_mutex_lock(&state_lock);
	st_signins++;
	pthread_mutex_unlock(&state_lock);
	logline("signed in, session open (session call %lld ms)", now_ms() - t0);
	return 0;
}

/* sign in and open a session; the caller holds net_lock */
static int do_sign_in(void)
{
	return sign_in_login() == 0 && sign_in_session() == 0 ? 0 : -1;
}

static void channels_path(char *out, size_t size, const char *suffix)
{
	snprintf(out, size, "%s/channels.tsv%s", state_dir, suffix);
}

/* builds the compact channel list when it is missing or over a week old; the caller holds net_lock */
static int ensure_channels(int force)
{
	char file[500], part[500];
	http_result res;
	reply r;
	js p;
	FILE *f;
	int rc, tries;

	channels_path(file, sizeof file, "");
	channels_path(part, sizeof part, ".part");
	if (!force && (f = fopen(file, "r")) != NULL) {
		char first[64];
		long long made = 0;

		/* a list made before categories were kept (no "v2" mark) is built again */
		if (fgets(first, sizeof first, f) && !strncmp(first, "#made\t", 6) && strstr(first, "\tv2"))
			made = atoll(first + 6);
		fclose(f);
		if (made && time(NULL) - (time_t)made < 7 * 24 * 3600)
			return 0;
	}
	for (tries = 0; tries < 2; tries++) {
		memset(&r, 0, sizeof r);
		reply_parser(&p, &r);
		r.list = fopen(part, "w");
		if (!r.list) {
			set_error("cannot write %s", part);
			return -1;
		}
		fprintf(r.list, "#made\t%lld\tv2\n", (long long)time(NULL));
		rc = api("POST", "get",
			 "{\"moduleList\":{\"modules\":[{\"moduleArea\":\"Discovery\",\"moduleType\":\"ChannelListing\","
			 "\"moduleRequest\":{\"consumeRequests\":[],\"resultTemplate\":\"responsive\",\"alerts\":[],"
			 "\"profileInfos\":[]}}]}}", &r, &p, &res);
		fclose(r.list);
		if (!rc && r.channels > 0) {
			remove(file);
			if (rename(part, file)) {
				set_error("cannot put the channel list in place");
				return -1;
			}
			pthread_mutex_lock(&state_lock);
			st_channels = r.channels;
			pthread_mutex_unlock(&state_lock);
			logline("channel list: %d channels, %d with a category, from a reply of %u bytes", r.channels,
				r.with_cats, (unsigned)res.body_bytes);
			return 0;
		}
		if (tries == 0 && (r.code == 201 || r.code == 208) && do_sign_in() == 0)
			continue;
		set_error("no channel list: HTTP %d, code %d %s %s", res.status, r.code, r.message, res.error);
		break;
	}
	remove(part);
	return -1;
}

/* finds a channel by id, number or name in the compact list */
static int lookup_channel(const char *want, char *id, char *guid, char *name, size_t size)
{
	char file[500], line[600];
	FILE *f;
	int found = 0;

	channels_path(file, sizeof file, "");
	f = fopen(file, "r");
	if (!f)
		return -1;
	while (!found && fgets(line, sizeof line, f)) {
		char *number = line, *cid, *cguid, *cname, *end;

		if (line[0] == '#' || !(cid = strchr(line, '\t')))
			continue;
		*cid++ = 0;
		if (!(cguid = strchr(cid, '\t')))
			continue;
		*cguid++ = 0;
		if (!(cname = strchr(cguid, '\t')))
			continue;
		*cname++ = 0;
		end = cname + strcspn(cname, "\t\r\n"); /* a fifth field (categories) may follow the name */
		*end = 0;
		if (same_text(want, cid) || same_text(want, number) || same_text(want, cname)) {
			snprintf(id, size, "%s", cid);
			snprintf(guid, size, "%s", cguid);
			snprintf(name, size, "%s", cname);
			found = 1;
		}
	}
	fclose(f);
	return found ? 0 : -1;
}

typedef struct {
	char id[160], guid[160], name[160];
	char query[2048];
	char variant_path[768], base[768];
} stream_info;

/*
 * Asks the service about one channel: its stream entries go into *r. The caller holds net_lock. (Its track
 * markers are not used: they are listed 45 to 105 s after a song starts; the titles come from look_poll.)
 */
static int tune_call(const stream_info *s, reply *r, http_result *res)
{
	char path[1000], eid[400], eguid[400], stamp[48];
	time_t now = time(NULL);
	js p;

	url_encode(s->id, eid, sizeof eid);
	url_encode(s->guid, eguid, sizeof eguid);
	strftime(stamp, sizeof stamp, "%Y-%m-%dT%H%%3A%M%%3A%S.000Z", gmtime(&now));
	snprintf(path, sizeof path,
		 "tune/now-playing-live?assetGUID=%s&ccRequestType=AUDIO_VIDEO&channelId=%s&hls_output_mode=custom"
		 "&marker_mode=all_separate_cue_points&result-template=web&time=%lld000&timestamp=%s",
		 eguid, eid, (long long)now, stamp);
	memset(r, 0, sizeof *r);
	reply_parser(&p, r);
	return api("GET", path, NULL, r, &p, res);
}

/* tunes the channel and finds its playlist; signs in again once when the service asks; the caller holds net_lock */
static int open_stream(stream_info *s)
{
	char path[2048], master_path[512], variant[256];
	http_result res;
	reply r;
	buf_t text = { 0 };
	int rc, tries, count;

	for (tries = 0; tries < 2; tries++) {
		if (!cookie_has_prefix("SXMAUTH") && do_sign_in())
			return -1;
		rc = tune_call(s, &r, &res);
		if (!rc && r.large_url[0] && stream_query(s->query, sizeof s->query) == 0)
			break;
		if (tries == 0) {
			logline("tune refused (HTTP %d, code %d %s); signing in again", res.status, r.code, r.message);
			if (do_sign_in())
				return -1;
			continue;
		}
		set_error("cannot tune %s: HTTP %d, code %d %s %s", s->name, res.status, r.code, r.message, res.error);
		return -1;
	}
	{
		const char *slash = strchr(r.large_url, '/');

		snprintf(master_path, sizeof master_path, "%s", slash ? slash : "/");
	}
	snprintf(path, sizeof path, "%s%s", master_path, s->query);
	rc = https("GET", LIVE_HOST, path, NULL, NULL, 0, body_to_buf, &text, &res);
	if (rc || res.status != 200 || !text.data ||
	    pick_variant((char *)text.data, serve_bitrate, variant, sizeof variant, &count)) {
		set_error("no playlist for %s: HTTP %d %s", s->name, res.status, res.error);
		buf_free(&text);
		return -1;
	}
	buf_free(&text);
	dir_of(master_path, s->base, sizeof s->base);
	snprintf(s->variant_path, sizeof s->variant_path, "%s/%s", s->base, variant);
	dir_of(s->variant_path, s->base, sizeof s->base);
	pthread_mutex_lock(&state_lock);
	st_retunes++;
	pthread_mutex_unlock(&state_lock);
	return 0;
}

static int send_all(mbedtls_net_context *c, const unsigned char *d, size_t n)
{
	while (n) {
		int rc = mbedtls_net_send(c, d, n);

		if (rc <= 0)
			return -1;
		d += rc;
		n -= (size_t)rc;
	}
	return 0;
}

static void send_text(mbedtls_net_context *c, int status, const char *reason, const char *type, const char *body)
{
	char head[256];
	int n = snprintf(head, sizeof head, "HTTP/1.0 %d %s\r\nContent-Type: %s\r\nContent-Length: %u\r\nConnection: close\r\n\r\n",
			 status, reason, type, (unsigned)strlen(body));

	if (send_all(c, (const unsigned char *)head, (size_t)n) == 0)
		send_all(c, (const unsigned char *)body, strlen(body));
}

static long long now_ms(void)
{
	struct timespec ts;

	clock_gettime(CLOCK_MONOTONIC, &ts);
	return (long long)ts.tv_sec * 1000 + ts.tv_nsec / 1000000;
}

/* ---------------------------------------------------------------- titles in the stream */

/*
 * A player that asks with "Icy-MetaData: 1" gets, after every ICY_INTERVAL bytes of audio, one length byte
 * (in 16-byte units) and that much text: "StreamTitle='Artist - Title';" when the title changed, else length 0.
 */
#define ICY_INTERVAL 8192
typedef struct {
	int on, announced;
	size_t until;
	char title[200], sent[200];
} icy_t;

/* block must hold 1 + 16 * 16 bytes */
static size_t icy_block(icy_t *icy, unsigned char *block)
{
	char text[240];
	size_t o, i;

	if (icy->announced && !strcmp(icy->title, icy->sent)) {
		block[0] = 0;
		return 1;
	}
	o = (size_t)snprintf(text, sizeof text, "StreamTitle='");
	for (i = 0; icy->title[i] && o < sizeof text - 4; i++) {
		char c = icy->title[i];

		if (c == ';' && i && icy->title[i - 1] == '\'')
			continue; /* "';" inside a title would end it early for the reader */
		text[o++] = (unsigned char)c < 32 ? ' ' : c;
	}
	if (i && icy->title[i - 1] == '\'')
		text[o++] = ' '; /* keeps a closing apostrophe ("Rockin'") apart from the end mark */
	text[o++] = '\'';
	text[o++] = ';';
	block[0] = (unsigned char)((o + 15) / 16);
	memset(block + 1, 0, (size_t)block[0] * 16);
	memcpy(block + 1, text, o);
	snprintf(icy->sent, sizeof icy->sent, "%s", icy->title);
	icy->announced = 1;
	return 1 + (size_t)block[0] * 16;
}

/* audio with the title blocks put in at their places */
static int icy_frame(icy_t *icy, const unsigned char *d, size_t n, buf_t *out)
{
	unsigned char block[1 + 16 * 16];

	while (n) {
		size_t part = n < icy->until ? n : icy->until;

		if (part && buf_add(out, d, part))
			return -1;
		d += part;
		n -= part;
		icy->until -= part;
		if (icy->until == 0) {
			if (buf_add(out, block, icy_block(icy, block)))
				return -1;
			icy->until = ICY_INTERVAL;
		}
	}
	return 0;
}

static long long wall_ms(void)
{
	struct timespec ts;

	clock_gettime(CLOCK_REALTIME, &ts);
	return (long long)ts.tv_sec * 1000 + ts.tv_nsec / 1000000;
}

/* one playing stream: its titles, the tie between the segment names' clock and the service's, and how much audio
 * the player has been handed */
typedef struct {
	icy_t icy;
	char channel[160];
	long long clock_offset; /* added to the time in a segment's name, gives ms since 1970 on the markers' clock */
	int have_clock;
	const char *clock_from; /* "playlist": its date tags; "arrival": when its newest segment was seen here */
	long long sent_ms, first_ms, next_poll, last_recover;
	int had_song;          /* a song's title has gone out on this stream */
	long long no_song_ms;  /* since when no song has been playing; 0 while one is */
} play_t;

/* audio handed to the player and not yet played, in ms */
static long long play_held(const play_t *pl)
{
	long long held = pl->first_ms ? pl->sent_ms - (now_ms() - pl->first_ms) : 0;

	return held < 0 ? 0 : held;
}

/* chooses the title for the segment about to go out: the cut at the moment the listener is hearing now */
static void play_title(play_t *pl, long long name_ts, long dur_ms)
{
	long long held, heard = 0;
	char title[200] = "", art[320] = "";

	if (!pl->first_ms)
		pl->first_ms = now_ms();
	held = play_held(pl);
	pthread_mutex_lock(&np_lock);
	if (pl->have_clock && name_ts > 0 && np_cuts && !strcmp(np_channel, pl->channel)) {
		const cut_t *c;

		heard = name_ts + pl->clock_offset - held + dur_ms / 2;
		c = cut_at(np_cuts, heard, time(NULL) - np_fetched < 300);
		cut_text(c, title, sizeof title);
		if (c && title[0])
			snprintf(art, sizeof art, "%s", c->art);
	}
	if (title[0]) {
		pl->had_song = 1;
		pl->no_song_ms = 0;
	} else {
		if (!pl->no_song_ms)
			pl->no_song_ms = now_ms();
		if (np_cuts && !strcmp(np_channel, pl->channel) && np_cuts->show[0] &&
		    show_due(pl->had_song, now_ms() - pl->no_song_ms)) {
			snprintf(title, sizeof title, "%s", np_cuts->show);
			snprintf(art, sizeof art, "%s", np_cuts->show_art);
		}
	}
	if (test_title_on) { /* a title put in by hand for a measurement (/debug/title/) */
		snprintf(title, sizeof title, "%s", test_title);
		art[0] = 0;
	}
	snprintf(np_title, sizeof np_title, "%s", title);
	snprintf(np_art, sizeof np_art, "%s", art);
	snprintf(np_clock_from, sizeof np_clock_from, "%s", pl->have_clock ? pl->clock_from : "none");
	np_clock_offset = pl->clock_offset;
	np_heard_ms = heard;
	np_held_ms = (long)held;
	pthread_mutex_unlock(&np_lock);
	if (strcmp(title, pl->icy.title)) {
		logline("now playing: %s", title[0] ? title : "(no song named)");
		snprintf(pl->icy.title, sizeof pl->icy.title, "%s", title);
	}
}

static int send_all(mbedtls_net_context *c, const unsigned char *d, size_t n);

static int play_send(mbedtls_net_context *client, play_t *pl, const unsigned char *d, size_t n, long dur_ms)
{
	int rc;

	if (pl->icy.on) {
		buf_t out = { 0 };

		rc = icy_frame(&pl->icy, d, n, &out) || send_all(client, out.data, out.len) ? -1 : 0;
		buf_free(&out);
	} else {
		rc = send_all(client, d, n);
	}
	pl->sent_ms += dur_ms;
	return rc;
}

/* where the sequence digits sit in a segment's name; 0 when the name has none */
static int name_parts(const char *name, int *prefix_len, int *digits)
{
	const char *last = strrchr(name, '_'), *p;
	int n = 0;

	if (!last || last == name)
		return 0;
	for (p = last - 1; p >= name && isdigit((unsigned char)*p); p--)
		n++;
	if (n < 5 || p < name || *p != '_')
		return 0;
	*prefix_len = (int)(p + 1 - name);
	*digits = n;
	return 1;
}

/* the name a segment with another sequence number would have, built on a known name */
static void name_for(const char *like, int prefix_len, int digits, long long seq, char *out, size_t size)
{
	snprintf(out, size, "%.*s%0*lld%s", prefix_len, like, digits, seq, like + prefix_len + digits);
}

/*
 * SiriusXM's segment names carry two numbers, "<channel>_<rate>_1_<time in ms>_<sequence>_v3.aac" (on the radio the
 * time advances by 9,752 or 9,751 ms per segment, the sequence by 1).
 * name_fields finds both; name_build writes a name with other values in the same places.
 */
static int name_fields(const char *name, int *ts_start, int *ts_digits, int *seq_start, int *seq_digits)
{
	const char *p;
	int n = 0;

	if (!name_parts(name, seq_start, seq_digits) || *seq_start < 2)
		return 0;
	for (p = name + *seq_start - 2; p >= name && isdigit((unsigned char)*p); p--)
		n++;
	if (n < 6 || p < name || *p != '_')
		return 0;
	*ts_start = (int)(p + 1 - name);
	*ts_digits = n;
	return 1;
}

static void name_build(const char *like, int ts_start, int ts_digits, int seq_start, int seq_digits, long long ts,
		       long long seq, char *out, size_t size)
{
	snprintf(out, size, "%.*s%0*lld_%0*lld%s", ts_start, like, ts_digits, ts, seq_digits, seq, like + seq_start + seq_digits);
}

static long long name_number(const char *name, int start, int digits)
{
	char text[24];

	if (digits <= 0 || digits >= (int)sizeof text)
		return -1;
	memcpy(text, name + start, (size_t)digits);
	text[digits] = 0;
	return atoll(text);
}

/*
 * Renews a session that has reached renew_after_s; called by a stream just after it sent a segment. A new sign-in
 * and the stream's token read again from it; the channel is not tuned again (if the stream host refuses the new
 * token, the next segment's 401 or 403 tunes it, as before). A failed renewal is tried again a minute later.
 */
static void renew_if_old(stream_info *s)
{
	time_t now = time(NULL);
	long long t0;
	int rc;

	int half;

	if (!session_opened || now - session_opened < renew_after_s || now < renew_next)
		return;
	t0 = now_ms();
	pthread_mutex_lock(&net_lock);
	half = renew_split && renew_stage == 0;
	if (half) { /* the login now, the session call after the next segment */
		rc = sign_in_login();
		if (rc == 0)
			renew_stage = 1;
	} else {
		rc = renew_stage == 1 ? sign_in_session() : do_sign_in();
		if (rc == 0)
			rc = stream_query(s->query, sizeof s->query);
	}
	if (rc) {
		renew_next = time(NULL) + 60;
		renew_stage = 0;
	}
	pthread_mutex_unlock(&net_lock);
	if (rc)
		logline("session renewal failed after %lld ms; tried again in a minute", now_ms() - t0);
	else if (half)
		logline("session renewal begun: logged in, the session call after the next segment (%lld ms)", now_ms() - t0);
	else
		logline("session renewed before it ran out, in %lld ms", now_ms() - t0);
}

/*
 * Fetches one segment by name on the kept connection, decodes it and sends its audio to the player.
 * Returns 0 sent (its playing time in *dur_ms), 1 not fetched (*http_status says why), 2 fetched but not
 * decodable, -1 the player has gone.
 */
static int send_one(mbedtls_net_context *client, stream_info *s, tls_conn *live, char *path, const char *name,
		    long long seq, int *http_status, long *dur_ms, play_t *pl, long long name_ts)
{
	static const int rates[] = { 96000, 88200, 64000, 48000, 44100, 32000, 24000, 22050, 16000, 12000, 11025, 8000, 7350,
				     0, 0, 0 };
	http_result res;
	buf_t seg = { 0 };
	size_t len;
	long at;
	int rc, frames, clean = 0, rate;

	snprintf(path, 4096, "%s/%s%s", s->base, name, s->query);
	pthread_mutex_lock(&net_lock);
	rc = https_ex("GET", LIVE_HOST, path, NULL, NULL, 0, NULL, live, body_to_buf, &seg, &res);
	pthread_mutex_unlock(&net_lock);
	pthread_mutex_lock(&state_lock);
	st_requests++;
	st_reused += res.reused;
	pthread_mutex_unlock(&state_lock);
	*http_status = res.status;
	if (rc || res.status != 200 || !seg.data) {
		buf_free(&seg);
		return 1;
	}
	len = seg.len;
	rc = aes_cbc_decrypt(stream_key, seq, seg.data, &len);
	at = rc ? -1 : adts_start(seg.data, len);
	if (at < 0) {
		buf_free(&seg);
		return 2;
	}
	frames = adts_frames(seg.data + at, len - (size_t)at, &clean);
	rate = rates[(seg.data[at + 2] >> 2) & 15];
	if (dur_ms && rate > 0 && frames > 0)
		*dur_ms = (long)((long long)frames * 1024 * 1000 / rate);
	play_title(pl, name_ts, *dur_ms);
	rc = play_send(client, pl, seg.data + at, len - (size_t)at, *dur_ms);
	pthread_mutex_lock(&state_lock);
	st_segments++;
	st_bytes += (long long)(len - (size_t)at);
	st_last_segment = time(NULL);
	pthread_mutex_unlock(&state_lock);
	buf_free(&seg);
	return rc ? -1 : 0;
}

/* ---------------------------------------------------------------- what is playing, from the public list */

/*
 * SiriusXM's own app reads a public list of what is playing on every channel (its configuration names the
 * address as "getLookaround"; no sign-in, also served on plain HTTP; about 235 KB). Under channels.<channel
 * guid>.cuts[] each entry has name, artistName, validFrom and, for songs, image.url (a key for the picture
 * server). Measured on one channel: new songs were listed 9 and 12 s after their start. The picture
 * server (the configuration's "image" baseUrl) takes base64 of {"key":...,"edits":[{"resize":{...}}]} and
 * answered a 240 x 240 JPEG of 11,568 bytes over plain HTTP.
 */
#define LOOK_HOST "lookaround-cache-prod.streaming.siriusxm.com"
#define LOOK_PATH "/playbackservices/v1/live/lookAround?delta=false"
#define IMG_HOST "imgsrv-sxm-prod-device.streaming.siriusxm.com"
#define LOOK_EVERY_MS 12000

typedef struct {
	char guid[48];
	cut_list *list;
	int channels;
	char name[96], artist[96], from[48], image[128];
	char sname[96], sfrom[48], simage[128]; /* the show entry being read */
} look_t;

/*
 * Where a picture address points. While serving, pictures are handed out by the relay itself (/art/...): the
 * radio's screen takes a picture from an address on the radio as it is, whereas a picture from outside goes
 * through Standalone Base's renderer, which took 5.3 s of processor for a 240 x 240 picture and made the audio
 * underrun and stop.
 */
static char art_prefix[80] = "http://" IMG_HOST "/";
static const char *art_suffix = "";

/* the picture server's address for one picture key, sized to the radio's screen; empty when it cannot be built */
static void art_address(const char *key, char *out, size_t size)
{
	char json[260];
	unsigned char b64[400];
	size_t n = 0, i;

	out[0] = 0;
	if (!key[0] || strlen(key) > 120 || strpbrk(key, "\"\\ "))
		return;
	snprintf(json, sizeof json, "{\"key\":\"%s\",\"edits\":[{\"resize\":{\"width\":240,\"height\":240}}]}", key);
	if (mbedtls_base64_encode(b64, sizeof b64, &n, (const unsigned char *)json, strlen(json)))
		return;
	for (i = 0; i < n; i++)
		b64[i] = b64[i] == '+' ? '-' : b64[i] == '/' ? '_' : b64[i];
	if (n + strlen(art_prefix) + strlen(art_suffix) + 1 < size)
		snprintf(out, size, "%s%.*s%s", art_prefix, (int)n, (const char *)b64, art_suffix);
}

static void look_value(js *p, const char *key, char type, const char *value)
{
	look_t *k = p->ctx;

	(void)type;
	if (!strcmp(js_parent(p, 0), "cuts") && !strcmp(js_parent(p, 1), "cuts") && !strcmp(js_parent(p, 2), k->guid)) {
		if (!strcmp(key, "name"))
			snprintf(k->name, sizeof k->name, "%s", value);
		else if (!strcmp(key, "artistName"))
			snprintf(k->artist, sizeof k->artist, "%s", value);
		else if (!strcmp(key, "validFrom"))
			snprintf(k->from, sizeof k->from, "%s", value);
	} else if (!strcmp(key, "url") && !strcmp(js_parent(p, 0), "image") && !strcmp(js_parent(p, 1), "cuts") &&
		   !strcmp(js_parent(p, 3), k->guid)) {
		snprintf(k->image, sizeof k->image, "%s", strlen(value) < sizeof k->image ? value : "");
	} else if (!strcmp(js_parent(p, 0), "shows") && !strcmp(js_parent(p, 1), "shows") && !strcmp(js_parent(p, 2), k->guid)) {
		if (!strcmp(key, "name"))
			snprintf(k->sname, sizeof k->sname, "%s", value);
		else if (!strcmp(key, "validFrom"))
			snprintf(k->sfrom, sizeof k->sfrom, "%s", value);
	} else if (!strcmp(key, "url") && !strcmp(js_parent(p, 0), "image") && !strcmp(js_parent(p, 1), "shows") &&
		   !strcmp(js_parent(p, 3), k->guid)) {
		snprintf(k->simage, sizeof k->simage, "%s", strlen(value) < sizeof k->simage ? value : "");
	}
}

static void look_end(js *p, const char *key, char type)
{
	look_t *k = p->ctx;

	if (type != '{')
		return;
	if (p->depth == 2 && !strcmp(js_parent(p, 0), "channels")) {
		k->channels++;
	} else if (!strcmp(key, "cuts") && !strcmp(js_parent(p, 0), "cuts") && !strcmp(js_parent(p, 1), k->guid)) {
		cut_t *c = &k->list->cur;

		memset(c, 0, sizeof *c);
		c->start_ms = iso_ms(k->from);
		snprintf(c->title, sizeof c->title, "%s", k->name);
		snprintf(c->artist, sizeof c->artist, "%s", k->artist);
		/*
		 * A song is an entry with a picture. Idents and talk breaks have none ("@siriusxm90son9 - 90s on 9",
		 * "Mack & Jen - 877-694-4871"); sent as titles they showed as songs with a
		 * looked-up picture of something else.
		 */
		c->song = k->name[0] && k->image[0] && !same_text(k->name, k->artist);
		art_address(k->image, c->art, sizeof c->art);
		if (c->start_ms > 0)
			cut_add(k->list);
		k->name[0] = k->artist[0] = k->from[0] = k->image[0] = 0;
	} else if (!strcmp(key, "shows") && !strcmp(js_parent(p, 0), "shows") && !strcmp(js_parent(p, 1), k->guid)) {
		long long from = iso_ms(k->sfrom);

		/* the newest listed show is the current one */
		if (k->sname[0] && from >= k->list->show_ms) {
			k->list->show_ms = from;
			snprintf(k->list->show, sizeof k->list->show, "%s", k->sname);
			k->list->show_art[0] = 0;
			if (k->simage[0])
				art_address(k->simage, k->list->show_art, sizeof k->list->show_art);
		}
		k->sname[0] = k->sfrom[0] = k->simage[0] = 0;
	}
}

static void look_parser(js *p, look_t *k, const char *guid, cut_list *list)
{
	memset(p, 0, sizeof *p);
	memset(k, 0, sizeof *k);
	snprintf(k->guid, sizeof k->guid, "%s", guid);
	k->list = list;
	p->on_value = look_value;
	p->on_end = look_end;
	p->ctx = k;
}

/*
 * One GET over plain HTTP; the body goes to the sink as it arrives; returns the HTTP status (200, or 206 for
 * a ranged read), or -1. extra is a further header line ending in CRLF, or NULL.
 */
static int http_plain(const char *host, const char *path, const char *extra, body_fn sink, void *ctx, size_t *bytes)
{
	mbedtls_net_context net;
	char head[2048];
	unsigned char block[4096];
	size_t have = 0;
	int n, status = -1, in_body = 0;

	*bytes = 0;
	mbedtls_net_init(&net);
	if (net_connect_deadline(&net, host, "80", CONNECT_MS)) {
		mbedtls_net_free(&net);
		return -1;
	}
	n = snprintf(head, sizeof head, "GET %s HTTP/1.0\r\nHost: %s\r\nUser-Agent: " AGENT "\r\nAccept: application/json\r\n"
		     "Accept-Encoding: identity\r\n%sConnection: close\r\n\r\n", path, host, extra ? extra : "");
	if (send_all(&net, (const unsigned char *)head, (size_t)n) == 0) {
		while ((n = mbedtls_net_recv_timeout(&net, block, sizeof block, 6000)) > 0) {
			const unsigned char *d = block;
			size_t len = (size_t)n;

			if (!in_body) {
				size_t take = len < sizeof head - 1 - have ? len : sizeof head - 1 - have;
				char *end;

				memcpy(head + have, d, take);
				have += take;
				head[have] = 0;
				end = strstr(head, "\r\n\r\n");
				if (!end) {
					if (have >= sizeof head - 1)
						break; /* headers longer than expected */
					continue;
				}
				if (sscanf(head, "HTTP/%*d.%*d %d", &status) != 1 || (status != 200 && status != 206))
					break;
				in_body = 1;
				/*
				 * Body bytes are in two places now: after the headers in what was copied to head, and
				 * in the part of this read that did not fit head (dropping that part leaves
				 * a hole of up to 2 KB in a picture or in the list).
				 */
				{
					size_t in_head = (size_t)(head + have - (end + 4));

					if (in_head) {
						*bytes += in_head;
						if (sink(ctx, (const unsigned char *)end + 4, in_head))
							break;
					}
				}
				d += take;
				len -= take;
			}
			if (len) {
				*bytes += len;
				if (sink(ctx, d, len))
					break;
			}
		}
	}
	mbedtls_net_free(&net);
	return status;
}

/*
 * Album pictures kept in memory. A song is listed some 30 s before it is heard; its picture is fetched then, by
 * the titles thread, so that it is at hand when the radio's screen asks for it.
 */
#define ART_KEPT 4
static pthread_mutex_t art_lock = PTHREAD_MUTEX_INITIALIZER;
static struct {
	char key[400];
	unsigned char *data;
	size_t len;
	long long used;
} art_kept[ART_KEPT];

/* the picture server's part of a picture address this relay hands out; 0 when the address is not one of them */
static int art_key_of(const char *address, char *key, size_t size)
{
	size_t pre = strlen(art_prefix), suf = strlen(art_suffix), n = strlen(address);

	if (n <= pre + suf || strncmp(address, art_prefix, pre) || strcmp(address + n - suf, art_suffix) || n - pre - suf >= size)
		return 0;
	memcpy(key, address + pre, n - pre - suf);
	key[n - pre - suf] = 0;
	return key[0] && strspn(key, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_=") == strlen(key);
}

/*
 * The applet names a title by its bytes written as hexadecimal, the first TITLE_HEX_BYTES of them
 * (SiriusXMMeta.lua, titleHex): it can form /art/now/<hex>.jpg the moment a title arrives, without asking.
 * hex_text reads that back; -1 when it is not such text.
 */
#define TITLE_HEX_BYTES 64
static int hex_text(const char *hex, char *out, size_t size)
{
	size_t n = 0;

	for (; hex[0] && hex[1]; hex += 2) {
		unsigned v;

		if (!isxdigit((unsigned char)hex[0]) || !isxdigit((unsigned char)hex[1]) || n + 1 >= size ||
		    sscanf(hex, "%2x", &v) != 1)
			return -1;
		out[n++] = (char)v;
	}
	out[n] = 0;
	return hex[0] ? -1 : (int)n;
}

/*
 * Does a kept song's title match what the applet named: wholly, or in its beginning when the name was cut at
 * TITLE_HEX_BYTES. Spaces, apostrophes and semicolons are passed over on both sides: the title block changes
 * some of them on the way to the player (icy_block).
 */
static int title_matches(const char *title, const char *named, int named_len)
{
	const char *skip = " \t';";

	if (named_len <= 0)
		return 0;
	for (;;) {
		title += strspn(title, skip);
		named += strspn(named, skip);
		if (!*named)
			return named_len >= TITLE_HEX_BYTES || !*title;
		if (*title != *named)
			return 0;
		title++;
		named++;
	}
}

/* a copy of the picture for a key, from memory or fetched now (and then kept); 0 when there is one */
static int art_get(const char *key, buf_t *out, int *from_memory)
{
	buf_t pic = { 0 };
	char path[440];
	size_t bytes = 0;
	int i, slot = 0, status;

	*from_memory = 0;
	pthread_mutex_lock(&art_lock);
	for (i = 0; i < ART_KEPT; i++)
		if (art_kept[i].data && !strcmp(art_kept[i].key, key)) {
			art_kept[i].used = now_ms();
			*from_memory = 1;
			status = buf_add(out, art_kept[i].data, art_kept[i].len);
			pthread_mutex_unlock(&art_lock);
			return status;
		}
	pthread_mutex_unlock(&art_lock);
	snprintf(path, sizeof path, "/%s", key);
	status = http_plain(IMG_HOST, path, NULL, body_to_buf, &pic, &bytes);
	if (status != 200 || !pic.data || pic.len < 100 || pic.len > 400000 || buf_add(out, pic.data, pic.len)) {
		buf_free(&pic);
		return -1;
	}
	pthread_mutex_lock(&art_lock);
	for (i = 1; i < ART_KEPT; i++)
		if (art_kept[i].used < art_kept[slot].used)
			slot = i; /* the one unused longest gives way */
	free(art_kept[slot].data);
	snprintf(art_kept[slot].key, sizeof art_kept[slot].key, "%s", key);
	art_kept[slot].data = pic.data; /* the buffer passes to the kept list */
	art_kept[slot].len = pic.len;
	art_kept[slot].used = now_ms();
	pthread_mutex_unlock(&art_lock);
	return 0;
}

/*
 * Where each channel's entry begins in the list, noted during a whole read. The order of the channels holds
 * and an entry moves by about 1 KB between reads (measured from a PC: 1,168 bytes at most in 5
 * minutes, for an entry 39 KB in), so later reads ask only for LOOK_WINDOW bytes around that place
 * ("Range", which the list's host honours with 206) instead of all 235 KB.
 */
#define LOOK_INDEX_MAX 700
#define LOOK_WINDOW 16384
#define LOOK_BEFORE 6000
static struct {
	char guid[37];
	long off;
} look_index[LOOK_INDEX_MAX];
static int look_index_count;
static struct {
	long pos, str_start;
	int depth, in_str, esc, str_len, pending;
	char str[40];
} rec;

/* follows the list's text as it arrives and notes every 36-character key met two levels down (a channel's guid) */
static void rec_feed(const unsigned char *d, size_t n)
{
	size_t i;

	for (i = 0; i < n; i++, rec.pos++) {
		char c = (char)d[i];

		if (rec.in_str) {
			if (rec.esc) {
				rec.esc = 0;
			} else if (c == '\\') {
				rec.esc = 1;
			} else if (c == '"') {
				rec.in_str = 0;
				rec.pending = rec.depth == 2 && rec.str_len == 36 && rec.str[8] == '-';
			} else {
				if (rec.str_len < (int)sizeof rec.str - 1)
					rec.str[rec.str_len] = c;
				rec.str_len++;
			}
		} else if (c == '"') {
			rec.in_str = 1;
			rec.str_start = rec.pos;
			rec.str_len = 0;
			rec.pending = 0;
		} else if (c == ':') {
			if (rec.pending && look_index_count < LOOK_INDEX_MAX) {
				memcpy(look_index[look_index_count].guid, rec.str, 36);
				look_index[look_index_count].guid[36] = 0;
				look_index[look_index_count++].off = rec.str_start;
			}
			rec.pending = 0;
		} else if (c == '{' || c == '[') {
			rec.depth++;
			rec.pending = 0;
		} else if (c == '}' || c == ']') {
			rec.depth--;
			rec.pending = 0;
		} else if (c != ' ' && c != '\t' && c != '\r' && c != '\n') {
			rec.pending = 0;
		}
	}
}

static int look_whole_sink(void *ctx, const unsigned char *data, size_t len)
{
	rec_feed(data, len);
	js_feed((js *)ctx, data, len);
	return 0;
}

static int look_index_find(const char *guid)
{
	int i;

	for (i = 0; i < look_index_count; i++)
		if (!strcmp(look_index[i].guid, guid))
			return i;
	return -1;
}

/* adds a channel's newly listed cuts to the kept ones and fetches their pictures ahead */
static void look_merge(const char *channel_id, cut_list *fresh, size_t bytes)
{
	char ahead[3][400];
	time_t now = time(NULL);
	int i, j, n_ahead = 0;

	pthread_mutex_lock(&np_lock);
	np_reads++;
	np_bytes = (long long)bytes;
	{
		int first = !np_cuts || strcmp(np_channel, channel_id);

		if (first) {
			free(np_cuts);
			np_cuts = calloc(1, sizeof *np_cuts);
			snprintf(np_channel, sizeof np_channel, "%s", channel_id);
		}
		for (i = 0; np_cuts && i < fresh->count; i++) {
			for (j = 0; j < np_cuts->count; j++)
				if (np_cuts->item[j].start_ms == fresh->item[i].start_ms)
					break;
			if (j < np_cuts->count)
				continue;
			np_cuts->cur = fresh->item[i];
			cut_add(np_cuts);
			if (n_ahead < 3 && art_key_of(fresh->item[i].art, ahead[n_ahead], sizeof ahead[0]))
				n_ahead++;
			if (!first && fresh->item[i].song) { /* songs only: a talk channel lists a ticker line every 10 s */
				np_listed_late = (long)(((long long)now * 1000 - fresh->item[i].start_ms) / 1000);
				logline("listed %ld s after its start: %s - %s", np_listed_late, fresh->item[i].artist,
					fresh->item[i].title);
			}
		}
		np_fetched = now;
		/* the channel's show: taken over when listed; its picture is fetched ahead like a song's */
		if (np_cuts && fresh->show[0] && (strcmp(np_cuts->show, fresh->show) || strcmp(np_cuts->show_art, fresh->show_art))) {
			snprintf(np_cuts->show, sizeof np_cuts->show, "%s", fresh->show);
			snprintf(np_cuts->show_art, sizeof np_cuts->show_art, "%s", fresh->show_art);
			np_cuts->show_ms = fresh->show_ms;
			logline("show: %s; picture %s", fresh->show, fresh->show_art[0] ? "named" : "none");
			if (n_ahead < 3 && art_key_of(fresh->show_art, ahead[n_ahead], sizeof ahead[0]))
				n_ahead++;
		}
	}
	pthread_mutex_unlock(&np_lock);
	for (i = 0; i < n_ahead; i++) {
		buf_t pic = { 0 };
		int had = 0;

		art_get(ahead[i], &pic, &had);
		buf_free(&pic);
	}
}

/*
 * Reads only the part of the list where the channel's entry was last seen. Returns 0 when the entry was read,
 * 1 when its place is not known or it was not wholly in the window (a whole read is then due), -1 when the
 * read failed.
 */
static int look_ranged(const char *channel_id, const char *guid)
{
	char range[64], needle[48];
	buf_t win = { 0 };
	js *p;
	look_t *k;
	cut_list *fresh;
	size_t bytes = 0, at, nlen;
	long start;
	int slot = look_index_find(guid), status, done = 0;

	if (slot < 0)
		return 1;
	start = look_index[slot].off > LOOK_BEFORE ? look_index[slot].off - LOOK_BEFORE : 0;
	snprintf(range, sizeof range, "Range: bytes=%ld-%ld\r\n", start, start + LOOK_WINDOW - 1);
	status = http_plain(LOOK_HOST, LOOK_PATH, range, body_to_buf, &win, &bytes);
	if (status != 206 || !win.data) {
		buf_free(&win);
		pthread_mutex_lock(&np_lock);
		np_failures++;
		pthread_mutex_unlock(&np_lock);
		return -1;
	}
	nlen = (size_t)snprintf(needle, sizeof needle, "\"%s\":{", guid);
	for (at = 0; at + nlen <= win.len; at++)
		if (win.data[at] == '"' && !memcmp(win.data + at, needle, nlen))
			break;
	if (at + nlen > win.len) {
		buf_free(&win);
		return 1;
	}
	p = malloc(sizeof *p);
	k = malloc(sizeof *k);
	fresh = calloc(1, sizeof *fresh);
	if (p && k && fresh) {
		size_t i;

		look_parser(p, k, guid, fresh);
		js_feed(p, (const unsigned char *)"{\"channels\":{", 13);
		for (i = at; i < win.len && !done; i++) {
			js_feed(p, win.data + i, 1);
			done = i > at + nlen && p->depth == 2 && !p->in_str; /* the channel's entry has closed */
		}
		if (done) {
			look_index[slot].off = start + (long)at;
			look_merge(channel_id, fresh, bytes);
		}
	}
	free(p);
	free(k);
	free(fresh);
	buf_free(&win);
	return done ? 0 : 1;
}

/* reads the whole list: notes where every channel's entry begins and takes this channel's cuts; 0 when read */
static int look_poll(const char *channel_id, const char *guid)
{
	js *p = malloc(sizeof *p);
	look_t *k = malloc(sizeof *k);
	cut_list *fresh = calloc(1, sizeof *fresh);
	size_t bytes = 0;
	int status = -1, ok;

	if (p && k && fresh) {
		look_parser(p, k, guid, fresh);
		memset(&rec, 0, sizeof rec);
		look_index_count = 0;
		status = http_plain(LOOK_HOST, LOOK_PATH, NULL, look_whole_sink, p, &bytes);
	}
	ok = status == 200 && p && p->depth == 0 && k->channels > 0;
	if (ok) {
		look_merge(channel_id, fresh, bytes);
	} else {
		look_index_count = 0;
		pthread_mutex_lock(&np_lock);
		np_failures++;
		pthread_mutex_unlock(&np_lock);
	}
	free(p);
	free(k);
	free(fresh);
	return ok ? 0 : -1;
}

/* the old body of look_poll, kept out of the build */
#if 0
static int look_poll_old(const char *channel_id, const char *guid)
{
	js *p = malloc(sizeof *p);
	look_t *k = malloc(sizeof *k);
	cut_list *fresh = calloc(1, sizeof *fresh);
	size_t bytes = 0;
	time_t now;
	int status = -1, i, j;

	if (p && k && fresh) {
		look_parser(p, k, guid, fresh);
		status = http_plain(LOOK_HOST, LOOK_PATH, NULL, js_sink, p, &bytes);
	}
	now = time(NULL);
	pthread_mutex_lock(&np_lock);
	np_reads++;
	np_bytes = (long long)bytes;
	if (status == 200 && p && p->depth == 0 && k->channels > 0) {
		int first = !np_cuts || strcmp(np_channel, channel_id);

		if (first) {
			free(np_cuts);
			np_cuts = calloc(1, sizeof *np_cuts);
			snprintf(np_channel, sizeof np_channel, "%s", channel_id);
		}
		for (i = 0; np_cuts && i < fresh->count; i++) {
			for (j = 0; j < np_cuts->count; j++)
				if (np_cuts->item[j].start_ms == fresh->item[i].start_ms)
					break;
			if (j < np_cuts->count)
				continue;
			np_cuts->cur = fresh->item[i];
			cut_add(np_cuts);
			if (!first) {
				np_listed_late = (long)(((long long)now * 1000 - fresh->item[i].start_ms) / 1000);
				logline("listed %ld s after its start: %s - %s", np_listed_late, fresh->item[i].artist,
					fresh->item[i].title);
			}
		}
		np_fetched = now;
	} else {
		np_failures++;
	}
	pthread_mutex_unlock(&np_lock);
	free(p);
	free(k);
	free(fresh);
	return status == 200 ? 0 : -1;
}
#endif

/* ---------------------------------------------------------------- audio first, and the titles thread */

#ifndef _WIN32
#include <dirent.h>
#include <sys/resource.h>
#include <sys/syscall.h>
#endif

/*
 * This radio has one small processor (ARM926, no floating point). Measured in steady play: the
 * player's decoder thread 35%, its main thread 14 to 28%, the audio output 14% (already real-time), this relay
 * 1 to 2%, and 11% while a channel starts. At ordinary priorities the decoder shared the processor equally
 * with everything else and its output underran at channel changes and whenever anything else was busy; with
 * the decoder thread at nice -15 the same channel changes gave no underrun. So the relay, which runs as root
 * and knows when a stream starts, raises every thread of the player except its main one (the decoder is one
 * of them; the others are idle), and keeps itself below ordinary priority.
 */
static void audio_first(void)
{
#ifndef _WIN32
	FILE *f = fopen("/var/run/squeezeplay.pid", "r");
	char dir[64];
	DIR *d;
	struct dirent *e;
	long pid = 0;
	int raised = 0;

	if (!f)
		return;
	if (fscanf(f, "%ld", &pid) != 1)
		pid = 0;
	fclose(f);
	if (pid <= 1)
		return;
	snprintf(dir, sizeof dir, "/proc/%ld/task", pid);
	d = opendir(dir);
	if (!d)
		return;
	while ((e = readdir(d)) != NULL) {
		long tid = atol(e->d_name);

		if (tid > 1 && tid != pid && getpriority(PRIO_PROCESS, (id_t)tid) > -15 &&
		    setpriority(PRIO_PROCESS, (id_t)tid, -15) == 0)
			raised++;
	}
	closedir(d);
	if (raised)
		logline("audio first: %d thread(s) of the player raised to nice -15", raised);
#endif
}

static void lower_this_thread(int nice_value)
{
#ifndef _WIN32
	setpriority(PRIO_PROCESS, (id_t)syscall(SYS_gettid), nice_value);
#else
	(void)nice_value;
#endif
}

/* the channel whose titles are wanted: set by the stream that plays, read by the titles thread */
static char want_id[160], want_guid[48];
/* when the channel was named ahead of its stream by a request for its picture (/art/show/); 0 once a stream plays */
static long long want_ahead_ms;

/*
 * One thread, at low priority, does everything that is not audio: it reads the titles of the playing channel
 * every LOOK_EVERY_MS (a ranged read; a whole read when the channel's place is not known) and fetches the
 * pictures of newly listed songs. Nothing here runs on a stream's own thread, so nothing here can delay audio.
 */
static void *titles_thread(void *arg)
{
	char id[160], guid[48], had[160] = "";
	long long next = 0, last_whole = -100000;

	(void)arg;
	lower_this_thread(15);
	for (;;) {
		int rc;

		mbedtls_net_usleep(400000);
		pthread_mutex_lock(&np_lock);
		if (want_ahead_ms && now_ms() - want_ahead_ms > 60000) { /* named ahead, but no stream followed */
			want_ahead_ms = 0;
			want_id[0] = want_guid[0] = 0;
		}
		snprintf(id, sizeof id, "%s", want_id);
		snprintf(guid, sizeof guid, "%s", want_guid);
		pthread_mutex_unlock(&np_lock);
		if (!id[0] || test_look_off) {
			had[0] = 0;
			continue;
		}
		if (strcmp(id, had)) { /* another channel: at once */
			snprintf(had, sizeof had, "%s", id);
			next = 0;
		}
		if (now_ms() < next)
			continue;
		rc = look_ranged(id, guid);
		if (rc == 1 && (look_index_count == 0 || now_ms() - last_whole > 60000)) {
			last_whole = now_ms();
			rc = look_poll(id, guid);
			if (rc == 0)
				logline("titles: the whole list read, %d channels placed", look_index_count);
		}
		next = now_ms() + LOOK_EVERY_MS;
	}
	return NULL;
}

/* checks 4e to 4h of --check: track markers, the date tags, the cut choice, the title blocks */
static int check_titles(void)
{
	int failed = 0;

	{ /* 4e. markers from a nested sample shaped like the service's answer (the shape as read on the radio) */
		static const char sample[] = "{\"ModuleListResponse\":{\"messages\":[{\"code\":100,\"message\":\"Successful\"}],"
			"\"status\":1,\"moduleList\":{\"modules\":[{\"moduleResponse\":{\"liveChannelData\":{\"markerLists\":["
			"{\"layer\":\"episode\",\"markers\":[{\"layer\":\"episode\",\"time\":5,\"duration\":3600.0,\"episode\":{"
			"\"title\":\"A Show\",\"show\":{\"creativeArts\":[{\"size\":\"MEDIUM\",\"url\":\"http://x/show.jpg\"}]}}}]},"
			"{\"layer\":\"cut\",\"markers\":["
			"{\"assetGUID\":\"a\",\"layer\":\"cut\",\"time\":1000000,\"timestamp\":{\"absolute\":\"x\"},\"duration\":165.4,"
			"\"cut\":{\"legacyIds\":{\"pid\":\"p\"},\"title\":\"First \\\"One\\\" \",\"artists\":[{\"name\":\"Hall & Oates\"},"
			"{\"name\":\"Caf\\u00e9\"}],\"album\":{\"title\":\"Alb\",\"creativeArts\":[{\"size\":\"THUMBNAIL\",\"url\":"
			"\"http://a/1_t.jpg\"},{\"size\":\"MEDIUM\",\"url\":\"http://a/1_m.jpg\"}]},\"cutContentType\":\"Song\"}},"
			"{\"layer\":\"cut\",\"time\":1165400,\"duration\":7.0,\"cut\":{\"title\":\"Ident\",\"artists\":[{\"name\":\"DJ\"}],"
			"\"cutContentType\":\"Link\"}},"
			"{\"layer\":\"cut\",\"time\":1173300,\"duration\":0.0,\"cut\":{\"title\":\"Open\",\"artists\":[{\"name\":\"B\"}],"
			"\"album\":{\"creativeArts\":[{\"url\":\"http://a/3_m.jpg\",\"size\":\"MEDIUM\"}]},\"cutContentType\":\"Song\"}}"
			"]}],\"hlsAudioInfos\":[{\"name\":\"primary\",\"size\":\"LARGE\",\"url\":\"u\"}]}}}]}}}";
		cut_list *l = calloc(1, sizeof *l);
		reply r;
		js p;
		char text[200];
		size_t at, n = strlen(sample);
		int ok, i;

		memset(&r, 0, sizeof r);
		r.cuts = l;
		reply_parser(&p, &r);
		for (at = 0; at < n; at += 5)
			js_feed(&p, (const unsigned char *)sample + at, n - at < 5 ? n - at : 5);
		ok = l && p.depth == 0 && r.code == 100 && l->count == 3 && !strcmp(r.large_url, "u") &&
		     l->item[0].start_ms == 1000000 && l->item[0].dur_ms == 165400 && l->item[0].song &&
		     !strcmp(l->item[0].title, "First \"One\"") && !strcmp(l->item[0].artist, "Hall & Oates, Caf\xc3\xa9") &&
		     !strcmp(l->item[0].art, "http://a/1_m.jpg") && !l->item[1].song && !l->item[1].art[0] &&
		     l->item[2].dur_ms == 0 && !strcmp(l->item[2].art, "http://a/3_m.jpg");
		say("  4e. Track markers from a nested sample in 5-byte pieces (3 cuts; a show's picture not taken): %s",
		    ok ? "PASS" : "FAIL");
		failed += !ok;
		/* 4f. the cut at a moment: inside, in the gap after a known end, the open one, an old list, before all */
		cut_text(cut_at(l, 1000000 + 60000, 1), text, sizeof text);
		ok = !strcmp(text, "Hall & Oates, Caf\xc3\xa9 - First \"One\"");
		cut_text(cut_at(l, 1165400 + 1000, 1), text, sizeof text);
		ok = ok && !text[0] && cut_at(l, 1165400 + 1000, 1) != NULL; /* the ident: a cut, but no title sent */
		ok = ok && cut_at(l, 1173300 - 1, 1) == NULL && cut_at(l, 999999, 1) == NULL;
		cut_text(cut_at(l, 1173300 + 500000, 1), text, sizeof text);
		ok = ok && !strcmp(text, "B - Open") && cut_at(l, 1173300 + 500000, 0) == NULL;
		for (i = 0; i < MAX_CUTS + 5; i++) { /* more markers than are kept: the newest stay */
			memset(&l->cur, 0, sizeof l->cur);
			l->cur.start_ms = 2000000 + i * 1000;
			cut_add(l);
		}
		ok = ok && l->count == MAX_CUTS && cut_at(l, 1000000 + 60000, 1) == NULL &&
		     cut_at(l, 2000000 + (MAX_CUTS + 4) * 1000, 1) != NULL;
		say("  4f. The cut at a moment (inside, gap, ident, open, old list, before all; newest kept): %s", ok ? "PASS" : "FAIL");
		failed += !ok;
		free(l);
	}
	{ /* 4g. date tags: a real marker's two forms of one moment agree; the segment clock tied to it */
		static const char list[] = "#EXTM3U\r\n#EXT-X-TARGETDURATION:10\r\n#EXT-X-MEDIA-SEQUENCE:416332\r\n"
			"#EXT-X-PROGRAM-DATE-TIME:2026-11-10T21:04:02.858Z\r\n#EXTINF:10,\r\n"
			"classicvinyl_64k_1_111069389433_00416332_v3.aac\r\n"
			"#EXT-X-PROGRAM-DATE-TIME:2026-11-10T21:04:12.610+0000\r\n#EXTINF:10,\r\n"
			"classicvinyl_64k_1_111069399185_00416333_v3.aac\r\n";
		media_playlist m;
		int ok;

		memset(&m, 0, sizeof m);
		media_sink(&m, (const unsigned char *)list, sizeof list - 1);
		media_finish(&m);
		ok = iso_ms("2026-11-10T21:04:12.610+0000") == 1794344652610LL && iso_ms("1970-01-01T00:00:00Z") == 0 &&
		     iso_ms("2024-02-29T23:59:59.999+00:00") == 1709251199999LL && iso_ms("2026-11-10T16:04:12.610-05:00") ==
		     1794344652610LL && iso_ms("not a date") == -1 && m.segments == 2 && m.has_clock &&
		     m.clock_offset == 1794344652610LL - 111069399185LL;
		say("  4g. Date tags read (a real marker's moment, a leap day, an offset); segment clock tied to them: %s",
		    ok ? "PASS" : "FAIL");
		failed += !ok;
	}
	{ /* 4h. title blocks: at every 8192nd audio byte, sent once per change, padded to 16, awkward apostrophes */
		icy_t icy;
		buf_t out = { 0 };
		unsigned char *audio = malloc(20000);
		size_t i, block_len;
		int ok;

		memset(&icy, 0, sizeof icy);
		icy.until = ICY_INTERVAL;
		snprintf(icy.title, sizeof icy.title, "A';B - Rockin'");
		for (i = 0; audio && i < 20000; i++)
			audio[i] = (unsigned char)(i % 251);
		ok = audio && icy_frame(&icy, audio, 5000, &out) == 0 && icy_frame(&icy, audio + 5000, 15000, &out) == 0;
		/* "StreamTitle='A'B - Rockin' ';" is 29 bytes: 2 units */
		block_len = 1 + 32;
		ok = ok && out.len == 20000 + block_len + 1 && !memcmp(out.data, audio, 8192) && out.data[8192] == 2 &&
		     !memcmp(out.data + 8193, "StreamTitle='A'B - Rockin' ';\0\0\0", 32) &&
		     !memcmp(out.data + 8192 + block_len, audio + 8192, 8192) && out.data[16384 + block_len] == 0 &&
		     !memcmp(out.data + 16384 + block_len + 1, audio + 16384, 20000 - 16384) && icy.until == 2 * 8192 + 8192 - 20000;
		icy.title[0] = 0; /* the song ended: an empty title is announced once */
		out.len = 0;
		ok = ok && icy_frame(&icy, audio, 8192, &out) == 0 && out.len == 8192 - (20000 - 16384) + 17 + (20000 - 16384) &&
		     out.data[8192 - (20000 - 16384)] == 1 && !memcmp(out.data + 8192 - (20000 - 16384) + 1, "StreamTitle='';\0", 16);
		say("  4h. Title blocks at every 8192nd byte, once per change, padded; apostrophes kept readable: %s",
		    ok ? "PASS" : "FAIL");
		failed += !ok;
		buf_free(&out);
		free(audio);
	}
	{ /* 4i. the public list: one channel's cuts out of several channels (the shape as read on the radio); the picture address */
		static const char sample[] = "{\"delta\":\"2026-11-10T21:53:00.381386Z\",\"channels\":{"
			"\"aaaaaaaa-0000-0000-0000-000000000001\":{\"cuts\":[{\"name\":\"Other\",\"artistName\":\"Someone\","
			"\"validFrom\":\"2026-11-10T21:50:02.596Z\",\"image\":{\"width\":450,\"height\":450,\"url\":\"live/c2/other.jpeg\"},"
			"\"isAd\":false,\"satMRefs\":[5407267]}],\"shows\":[]},"
			"\"194adbca-34d6-cb94-b153-3488ee563308\":{\"cuts\":["
			"{\"name\":\"90s on 9\",\"artistName\":\"@siriusxm90son9\",\"validFrom\":\"2026-11-10T21:54:54.871Z\","
			"\"isAd\":false,\"satMRefs\":[1]},"
			"{\"name\":\"Mr. Know It All\",\"artistName\":\"Teddy Swims\",\"validFrom\":\"2026-11-10T21:56:59.380Z\","
			"\"image\":{\"width\":450,\"height\":450,\"url\":\"live/da/dacf94f4561f95a4c566228864ecd74d_1794347087.jpeg\"},"
			"\"isAd\":false,\"satMRefs\":[2,3]}],"
			"\"shows\":[{\"name\":\"A Show\",\"validFrom\":\"2026-11-10T21:48:33.472Z\",\"image\":{\"width\":1920,"
			"\"height\":1920,\"url\":\"if/9b/show.png\"}}]},"
			"\"aaaaaaaa-0000-0000-0000-000000000003\":{\"cuts\":[{\"name\":\"Team\",\"artistName\":\"Team\","
			"\"validFrom\":\"2026-11-10T05:00:00.551Z\",\"isAd\":false}],\"shows\":[],\"pxp\":true}}}";
		cut_list *l = calloc(1, sizeof *l);
		look_t k;
		js p;
		char text[200], json[260];
		unsigned char plain[260];
		size_t at, n = strlen(sample), got = 0, i;
		const char *b64;
		int ok;

		look_parser(&p, &k, "194adbca-34d6-cb94-b153-3488ee563308", l);
		for (at = 0; at < n; at += 5)
			js_feed(&p, (const unsigned char *)sample + at, n - at < 5 ? n - at : 5);
		ok = l && p.depth == 0 && k.channels == 3 && l->count == 2 && !l->item[0].song && !l->item[0].art[0] &&
		     l->item[1].song && l->item[1].start_ms == iso_ms("2026-11-10T21:56:59.380Z");
		cut_text(cut_at(l, l->item[1].start_ms + 1000, 1), text, sizeof text);
		ok = ok && !strcmp(text, "Teddy Swims - Mr. Know It All");
		cut_text(cut_at(l, l->item[1].start_ms - 1000, 1), text, sizeof text);
		ok = ok && !text[0]; /* the ident before it: no title */
		/* the picture address: the host, then base64 (the URL alphabet) of the parameters the picture server took */
		snprintf(json, sizeof json, "{\"key\":\"live/da/dacf94f4561f95a4c566228864ecd74d_1794347087.jpeg\",\"edits\":"
			 "[{\"resize\":{\"width\":240,\"height\":240}}]}");
		b64 = l->item[1].art + strlen("http://" IMG_HOST "/");
		ok = ok && !strncmp(l->item[1].art, "http://" IMG_HOST "/", strlen("http://" IMG_HOST "/")) && !strpbrk(b64, "+/");
		{
			char std[320];

			snprintf(std, sizeof std, "%s", b64);
			for (i = 0; std[i]; i++)
				std[i] = std[i] == '-' ? '+' : std[i] == '_' ? '/' : std[i];
			ok = ok && mbedtls_base64_decode(plain, sizeof plain - 1, &got, (const unsigned char *)std, strlen(std)) == 0 &&
			     got == strlen(json) && !memcmp(plain, json, got);
		}
		art_address("bad \"key\"", text, sizeof text);
		ok = ok && !text[0];
		/* the channel's show and its picture (the other channels' empty show lists leave it alone) */
		ok = ok && !strcmp(l->show, "A Show") && l->show_ms == iso_ms("2026-11-10T21:48:33.472Z") &&
		     !strncmp(l->show_art, "http://" IMG_HOST "/", strlen("http://" IMG_HOST "/"));
		/* when the show's name goes out: at once before any song, between songs only after 30 s without one */
		ok = ok && show_due(0, 0) && !show_due(1, 0) && !show_due(1, SHOW_AFTER_MS - 1) && show_due(1, SHOW_AFTER_MS);
		say("  4i. Public list: one channel's cuts out of three, ident without title, picture address round trip, the show: %s",
		    ok ? "PASS" : "FAIL");
		failed += !ok;
		free(l);
	}
	{ /* 4j. a title named in hex by the applet */
		char text[80];
		int ok;

		ok = hex_text("524f53c389202d206e657720747269636b", text, sizeof text) == 17 &&
		     !strcmp(text, "ROS\xc3\x89 - new trick") && title_matches("ROS\xc3\x89 - new trick", text, 17) &&
		     !title_matches("ROSE - new trick", text, 17) && !title_matches("ROS\xc3\x89 - new trick 2", text, 17) &&
		     hex_text("abc", text, sizeof text) == -1 && hex_text("zz", text, sizeof text) == -1 &&
		     !title_matches("anything", "", 0) &&
		     /* what the title block does to apostrophes does not matter; a name cut at 64 bytes matches by its start */
		     title_matches("A';B - Rockin'", "A'B - Rockin'", 13) && title_matches("Guns N' Roses - Sweet Child O' Mine", "Guns N' Roses - Sweet Child O' Mine", 35) &&
		     title_matches("0123456789012345678901234567890123456789012345678901234567890123456789",
				   "0123456789012345678901234567890123456789012345678901234567890123", 64) &&
		     !title_matches("0123456789", "012345", 6);
		say("  4j. A title named in hex read back; matched whole, by its start when cut, apostrophes aside: %s", ok ? "PASS" : "FAIL");
		failed += !ok;
	}
	return failed;
}

/* check 7 of --check, online: the public list is read over plain HTTP and names many channels */
static int check_look_online(void)
{
	js *p = malloc(sizeof *p);
	look_t *k = malloc(sizeof *k);
	cut_list *l = calloc(1, sizeof *l);
	size_t bytes = 0;
	int status = -1, ok;

	if (p && k && l) {
		look_parser(p, k, "194adbca-34d6-cb94-b153-3488ee563308", l);
		status = http_plain(LOOK_HOST, LOOK_PATH, NULL, js_sink, p, &bytes);
	}
	ok = status == 200 && p->depth == 0 && k->channels > 100 && l->count > 0;
	say("  7. Public list over plain HTTP: status %d, %u bytes, %d channels, %d cuts for the sample channel%s%s: %s", status,
	    (unsigned)bytes, k ? k->channels : 0, l ? l->count : 0, ok && l->count ? "; newest: " : "",
	    ok && l->count ? l->item[l->count - 1].title : "", ok ? "PASS" : "FAIL");
	free(p);
	free(k);
	free(l);
	{ /* 7b. the way the relay reads it while playing: once whole (every channel placed), then by range */
		static const char *sample[] = { "194adbca-34d6-cb94-b153-3488ee563308", "f2f46a3e-7d4f-c900-ab8a-ca93489ca701" };
		int whole = look_poll("check", sample[0]), placed = look_index_count, r1, r2, r3, ok2;
		long long whole_bytes = np_bytes, ranged_bytes;

		r1 = look_ranged("check", sample[0]);
		ranged_bytes = np_bytes;
		r2 = look_ranged("check2", sample[1]);
		r3 = look_ranged("check", "00000000-0000-0000-0000-000000000000"); /* a channel that is not there */
		ok2 = whole == 0 && placed > 100 && r1 == 0 && r2 == 0 && r3 == 1 && ranged_bytes > 0 && ranged_bytes <= LOOK_WINDOW &&
		      np_cuts && np_cuts->count > 0;
		say("  7b. Whole read %lld bytes, %d channels placed; ranged reads %lld bytes each, two channels found, an "
		    "unknown one refused: %s", whole_bytes, placed, ranged_bytes, ok2 ? "PASS" : "FAIL");
		ok = ok && ok2;
	}
	return !ok;
}

/* while a stream plays: the public list of what is playing, read again every LOOK_EVERY_MS */
static void play_poll(play_t *pl, stream_info *s)
{
	/* the titles are read by the titles thread; a stream only says which channel it plays (see serve_stream) */
	(void)pl;
	(void)s;
}

static void serve_stream(mbedtls_net_context *client, const char *want, int icy)
{
	char head[400];
	play_t *pl = calloc(1, sizeof *pl);
	stream_info *s = calloc(1, sizeof *s);
	media_playlist *m = malloc(sizeof *m);
	char *path = malloc(4096);
	tls_conn *live = calloc(1, sizeof *live); /* one kept connection to the stream host */
	long long last = -1, want_seq = -1, want_base = 0, want_d1 = 0, want_d2 = 0;
	long seg_dur_ms = 0;
	int generation = -1, failures = 0, ok, tail_ok = 0, target = 10;

	if (!s || !m || !path || !live || !pl) {
		send_text(client, 500, "Error", "text/plain", "out of memory\n");
		goto done;
	}
	pthread_mutex_lock(&net_lock);
	ok = ensure_channels(0) == 0 && lookup_channel(want, s->id, s->guid, s->name, sizeof s->id) == 0;
	if (!ok && ensure_channels(0) == 0)
		set_error("no channel named %s", want);
	ok = ok && open_stream(s) == 0;
	if (ok)
		generation = ++stream_generation; /* only a request that can play ends the stream before it */
	pthread_mutex_unlock(&net_lock);
	if (!ok) {
		char msg[260];

		pthread_mutex_lock(&state_lock);
		snprintf(msg, sizeof msg, "%s\n", st_error[0] ? st_error : "cannot start the stream");
		pthread_mutex_unlock(&state_lock);
		send_text(client, 502, "Bad Gateway", "text/plain", msg);
		goto done;
	}
	pl->icy.on = icy;
	pl->icy.until = ICY_INTERVAL;
	snprintf(pl->channel, sizeof pl->channel, "%s", s->id);
	audio_first();
	pthread_mutex_lock(&np_lock);
	snprintf(want_id, sizeof want_id, "%s", s->id);
	snprintf(want_guid, sizeof want_guid, "%s", s->guid);
	want_ahead_ms = 0;
	pthread_mutex_unlock(&np_lock);
	{ /* give the titles thread up to 1.5 s to have this channel's titles before the first audio is labelled */
		int i, have = 0;

		for (i = 0; i < 6 && !have; i++) {
			pthread_mutex_lock(&np_lock);
			have = np_cuts && !strcmp(np_channel, s->id) && time(NULL) - np_fetched < 30;
			pthread_mutex_unlock(&np_lock);
			if (!have)
				mbedtls_net_usleep(250000);
		}
	}
	{
		char plain[160];
		size_t i;

		snprintf(plain, sizeof plain, "%s", s->name);
		for (i = 0; plain[i]; i++)
			if ((unsigned char)plain[i] < 32)
				plain[i] = ' ';
		snprintf(head, sizeof head, "HTTP/1.0 200 OK\r\nContent-Type: audio/aac\r\nCache-Control: no-cache\r\n%s%s%s"
			 "Connection: close\r\n\r\n", icy ? "icy-metaint: 8192\r\nicy-name: SiriusXM " : "", icy ? plain : "",
			 icy ? "\r\n" : "");
	}
	if (send_all(client, (const unsigned char *)head, strlen(head)))
		goto done;
	pthread_mutex_lock(&state_lock);
	snprintf(st_channel, sizeof st_channel, "%s (%s)", s->name, s->id);
	st_error[0] = 0;
	st_started = time(NULL);
	pthread_mutex_unlock(&state_lock);
	logline("stream start: %s (%s) at %dk", s->name, s->id, serve_bitrate);

	while (generation == stream_generation && failures < 12) {
		http_result res;
		int back, sent = 0, rc;

		memset(m, 0, sizeof *m);
		m->ranged = tail_ok; /* after one full read whose names carried the sequences, only the tail is asked for */
		snprintf(path, 4096, "%s%s", s->variant_path, s->query);
		pthread_mutex_lock(&net_lock);
		rc = https_ex("GET", LIVE_HOST, path, NULL, NULL, 0, tail_ok ? "Range: bytes=-4000\r\n" : NULL, live, media_sink,
			      m, &res);
		pthread_mutex_unlock(&net_lock);
		media_finish(m);
		if (!rc && res.status == 200 && tail_ok) {
			/* the host ignored the range and sent everything: the first line was dropped, which is harmless */
		}
		if (rc || (res.status != 200 && res.status != 206) || m->segments == 0) {
			failures++;
			tail_ok = 0;
			conn_close(live);
			logline("playlist: HTTP %d %s (failure %d)", res.status, res.error, failures);
			if (res.status == 401 || res.status == 403 || failures % 3 == 0) {
				pthread_mutex_lock(&net_lock);
				open_stream(s);
				pthread_mutex_unlock(&net_lock);
			}
			mbedtls_net_usleep(3000000);
			continue;
		}
		if (!m->ranged) {
			tail_ok = !m->name_mismatch;
			if (m->target > 0)
				target = m->target;
			pthread_mutex_lock(&state_lock);
			st_playlist_bytes = (long long)res.body_bytes;
			st_playlist_reads++;
			pthread_mutex_unlock(&state_lock);
		} else {
			pthread_mutex_lock(&state_lock);
			st_tail_bytes = (long long)res.body_bytes;
			st_tail_reads++;
			pthread_mutex_unlock(&state_lock);
		}
		if (m->has_clock) {
			pl->clock_offset = m->clock_offset;
			pl->have_clock = 1;
			pl->clock_from = "playlist";
		} else if (!pl->have_clock && !m->ranged) {
			/* no date tags: the newest listed segment is taken to end about now */
			long long sq0 = 0;
			const char *newest = media_recent(m, 0, &sq0);
			int ts = 0, tsd = 0, sq = 0, sqd = 0;

			if (newest && name_fields(newest, &ts, &tsd, &sq, &sqd)) {
				pl->clock_offset = wall_ms() - (name_number(newest, ts, tsd) + (long long)target * 1000);
				pl->have_clock = 1;
				pl->clock_from = "arrival";
			}
		}
		if (last < 0)
			last = m->sequence - 1 - STREAM_BEHIND; /* start this far behind the newest, and stay there */
		for (back = TAIL - 1; back >= 0 && generation == stream_generation; back--) {
			long long seq = 0;
			const char *name = media_recent(m, back, &seq);
			buf_t seg = { 0 };
			size_t len;
			long at;

			if (!name || seq <= last)
				continue;
			if (play_held(pl) > 40000)
				break; /* the player holds enough: the rest go out one per segment length, staying behind */
			if (seq == want_seq) { /* the segment the by-name guesses missed: what was its real time step? */
				int ts = 0, tsd = 0, sq = 0, sqd = 0;

				if (name_fields(name, &ts, &tsd, &sq, &sqd)) {
					pthread_mutex_lock(&state_lock);
					snprintf(st_resync + strlen(st_resync), sizeof st_resync - strlen(st_resync), "%lld:%lld(tried %lld,%lld) ",
						 seq, name_number(name, ts, tsd) - want_base, want_d1, want_d2);
					pthread_mutex_unlock(&state_lock);
				}
				want_seq = -1;
			}
			snprintf(path, 4096, "%s/%s%s", s->base, name, s->query);
			pthread_mutex_lock(&net_lock);
			rc = https_ex("GET", LIVE_HOST, path, NULL, NULL, 0, NULL, live, body_to_buf, &seg, &res);
			pthread_mutex_unlock(&net_lock);
			pthread_mutex_lock(&state_lock);
			st_requests++;
			st_reused += res.reused;
			pthread_mutex_unlock(&state_lock);
			if (rc || res.status != 200 || !seg.data) {
				failures++;
				logline("segment %lld: HTTP %d %s (failure %d)", seq, res.status, res.error, failures);
				buf_free(&seg);
				if (res.status == 401 || res.status == 403) {
					pthread_mutex_lock(&net_lock);
					open_stream(s);
					pthread_mutex_unlock(&net_lock);
				}
				break; /* read the playlist again and retry from the same place */
			}
			len = seg.len;
			rc = aes_cbc_decrypt(stream_key, seq, seg.data, &len);
			at = rc ? -1 : adts_start(seg.data, len);
			if (at < 0) {
				failures++;
				logline("segment %lld: not decoded (%d)", seq, rc);
				buf_free(&seg);
				last = seq;
				continue;
			}
			{ /* this segment's playing time, from its own audio frames */
				static const int rates[] = { 96000, 88200, 64000, 48000, 44100, 32000, 24000, 22050, 16000, 12000,
							     11025, 8000, 7350, 0, 0, 0 };
				int whole = 0, frames = adts_frames(seg.data + at, len - (size_t)at, &whole);
				int rate = rates[(seg.data[at + 2] >> 2) & 15];

				if (frames > 0 && rate > 0)
					seg_dur_ms = (long)((long long)frames * 1024 * 1000 / rate);
			}
			{
				int ts = 0, tsd = 0, sq = 0, sqd = 0;

				play_title(pl, name_fields(name, &ts, &tsd, &sq, &sqd) ? name_number(name, ts, tsd) : 0, seg_dur_ms);
			}
			rc = play_send(client, pl, seg.data + at, len - (size_t)at, seg_dur_ms);
			pthread_mutex_lock(&state_lock);
			st_segments++;
			st_bytes += (long long)(len - (size_t)at);
			st_last_segment = time(NULL);
			pthread_mutex_unlock(&state_lock);
			buf_free(&seg);
			if (rc) {
				logline("stream end: the player closed the connection");
				goto done;
			}
			last = seq;
			failures = 0;
			sent++;
			renew_if_old(s);
		}
		/*
		 * Caught up. Where the two newest names differ only in their sequence digits, the next names are
		 * known without the playlist: ask for each segment by name when its predecessor's playing time has
		 * passed. The playlist is read again only after four misses in a row.
		 */
		{
			long long sa = 0, sb = 0;
			const char *b = NULL, *a = NULL;
			char like[200], next[200];
			int k;

			/* the last segment sent and the one before it, wherever they stand in the list */
			for (k = 0; k < TAIL - 1; k++) {
				b = media_recent(m, k, &sb);
				if (!b || sb <= last)
					break;
			}
			a = b && sb == last ? media_recent(m, k + 1, &sa) : NULL;
			int prefix_len = 0, digits = 0;
			int ts_start = 0, ts_digits = 0, seq_start = 0, seq_digits = 0, a_ts_start = 0, a_ts_digits = 0,
			    a_seq_start = 0, a_seq_digits = 0;
			long long base_ts = 0, d1 = 0, d2 = 0, used = 0;

			pthread_mutex_lock(&state_lock);
			snprintf(st_name_prev, sizeof st_name_prev, "%s", a ? a : "");
			snprintf(st_name_last, sizeof st_name_last, "%s", b ? b : "");
			snprintf(st_by_name, sizeof st_by_name, "%s",
				 !a || !b ? "the last two sent are not in the list" : sb != sa + 1 ? "the two are not consecutive" :
				 sb != last ? "the last sent is not in the list" : !name_parts(b, &prefix_len, &digits) ?
				 "no sequence digits in the name" : "names differ beyond the sequence digits");
			pthread_mutex_unlock(&state_lock);
			if (a && b && sb == sa + 1 && sb == last && name_parts(b, &prefix_len, &digits)) {
				int fields_ok;

				snprintf(like, sizeof like, "%s", b);
				next[0] = 0;
				fields_ok = name_fields(b, &ts_start, &ts_digits, &seq_start, &seq_digits) &&
					    name_fields(a, &a_ts_start, &a_ts_digits, &a_seq_start, &a_seq_digits) &&
					    a_ts_start == ts_start && a_ts_digits == ts_digits && a_seq_start == seq_start &&
					    a_seq_digits == seq_digits;
				if (fields_ok) {
					base_ts = name_number(b, ts_start, ts_digits);
					d1 = d2 = base_ts - name_number(a, ts_start, ts_digits);
					name_build(like, ts_start, ts_digits, seq_start, seq_digits, base_ts - d1, sa, next, sizeof next);
					fields_ok = d1 > (long long)target * 500 && d1 < (long long)target * 1500;
				}
				/* the older name must come out exactly when rebuilt from the newer one */
				if (fields_ok && !strcmp(next, a)) {
					pthread_mutex_lock(&state_lock);
					snprintf(st_by_name, sizeof st_by_name, "in use");
					pthread_mutex_unlock(&state_lock);
					long dur_ms = seg_dur_ms > 0 ? seg_dur_ms : (long)target * 1000 - 250;
					long long due = now_ms() + dur_ms;
					int misses = 0;

					while (generation == stream_generation && misses < 2) {
						int status = 0, r;

						while (now_ms() < due && generation == stream_generation) {
							play_poll(pl, s);
							mbedtls_net_usleep(250000);
						}
						if (generation != stream_generation)
							break;
						{
							/*
							 * The time step is the segment's playing time less about 1 ms (9,751 or 9,752 for
							 * 9,752.4 ms of audio), and now and then 1/64 s to either side of that (9,736 and
							 * 9,767 were read on the radio). Tried in that order: the usual pair, then
							 * one and two 64ths away.
							 */
							static const int sixtyfourths[] = { 0, 1, -1, 2, -2 };
							long long cands[10], center_us = (long long)dur_ms * 1000 - 500;
							int nc = 0, ci;

							for (ci = 0; ci < 5; ci++) {
								long long v = (center_us + sixtyfourths[ci] * 15625LL) / 1000;

								cands[nc++] = v;
								cands[nc++] = v + 1;
							}
							r = 1;
							for (ci = 0; ci < nc && generation == stream_generation; ci++) {
								name_build(like, ts_start, ts_digits, seq_start, seq_digits, base_ts + cands[ci],
									   last + 1, next, sizeof next);
								r = send_one(client, s, live, path, next, last + 1, &status, &dur_ms, pl,
									     base_ts + cands[ci]);
								if (r != 1) {
									used = cands[ci];
									break;
								}
								if (status == 401 || status == 403)
									break; /* refused, not missing: the other names would be refused too */
							}
						}
						if (r == -1) {
							logline("stream end: the player closed the connection");
							goto done;
						}
						if (r == 0) {
							last++;
							base_ts += used;
							d2 = d1;
							d1 = used;
							misses = 0;
							failures = 0;
							due += dur_ms;
							if (due < now_ms())
								due = now_ms(); /* behind: go on at once */
							pthread_mutex_lock(&state_lock);
							st_predicted++;
							pthread_mutex_unlock(&state_lock);
							renew_if_old(s); /* the next segment is a segment-length away */
							continue;
						}
						misses++;
						pthread_mutex_lock(&state_lock);
						st_misses++;
						pthread_mutex_unlock(&state_lock);
						if (r == 2) {
							logline("segment %lld: not decoded; skipped", last + 1);
							last++;
							base_ts += used;
						} else if (status == 401 || status == 403) {
							pthread_mutex_lock(&net_lock);
							open_stream(s);
							pthread_mutex_unlock(&net_lock);
						}
						due = now_ms() + 1500;
					}
					if (generation == stream_generation)
						logline("segments by name missed %d times; reading the playlist again", misses);
					want_seq = last + 1;
					want_base = base_ts;
					want_d1 = d1;
					want_d2 = d2;
					tail_ok = 0;
					continue;
				}
			}
		}
		/* names not predictable: the next segment is a segment-length away, so wait most of that; then look every 2 s */
		{
			int wait = sent ? (target > 3 ? target - 2 : 1) : 2, i;

			for (i = 0; i < wait * 4 && generation == stream_generation; i++) {
				play_poll(pl, s);
				mbedtls_net_usleep(250000);
			}
		}
	}
	logline(failures >= 12 ? "stream end: too many failures" : "stream end: replaced by a newer request");
done:
	conn_close(live);
	free(live);
	pthread_mutex_lock(&state_lock);
	if (s && generation == stream_generation)
		st_channel[0] = 0;
	pthread_mutex_unlock(&state_lock);
	if (s && generation == stream_generation) {
		pthread_mutex_lock(&np_lock);
		np_title[0] = np_art[0] = 0;
		want_id[0] = want_guid[0] = 0; /* nothing plays: the titles thread rests */
		pthread_mutex_unlock(&np_lock);
	}
	free(pl);
	free(s);
	free(m);
	free(path);
}

static void serve_file(mbedtls_net_context *client, const char *file, const char *type)
{
	FILE *f = fopen(file, "rb");
	char head[200];
	unsigned char block[4096];
	long size;
	size_t n;

	if (!f) {
		send_text(client, 404, "Not Found", "text/plain", "not available yet\n");
		return;
	}
	fseek(f, 0, SEEK_END);
	size = ftell(f);
	fseek(f, 0, SEEK_SET);
	n = (size_t)snprintf(head, sizeof head, "HTTP/1.0 200 OK\r\nContent-Type: %s\r\nContent-Length: %ld\r\nConnection: close\r\n\r\n",
			     type, size);
	if (send_all(client, (const unsigned char *)head, n) == 0)
		while ((n = fread(block, 1, sizeof block, f)) > 0 && send_all(client, block, n) == 0)
			;
	fclose(f);
}

static void *client_thread(void *arg)
{
	mbedtls_net_context *client = arg;
	char request[2048], target[1024], want[400];
	size_t have = 0;

	while (have < sizeof request - 1) {
		int rc = mbedtls_net_recv_timeout(client, (unsigned char *)request + have, sizeof request - 1 - have, 10000);

		if (rc <= 0)
			break;
		have += (size_t)rc;
		request[have] = 0;
		if (strstr(request, "\r\n\r\n"))
			break;
	}
	request[have] = 0;
	target[0] = 0;
	if (sscanf(request, "GET %1023s", target) != 1) {
		send_text(client, 400, "Bad Request", "text/plain", "GET only\n");
	} else if (!strncmp(target, "/stream/", 8)) {
		char *dot;

		url_decode(target + 8, want, sizeof want);
		dot = strrchr(want, '.');
		if (dot && !strcmp(dot, ".aac"))
			*dot = 0;
		{ /* did the player ask for titles in the stream? */
			size_t i;
			int icy;

			for (i = 0; request[i]; i++)
				request[i] = (char)tolower((unsigned char)request[i]);
			icy = strstr(request, "\r\nicy-metadata: 1") != NULL || strstr(request, "\r\nicy-metadata:1") != NULL;
			serve_stream(client, want, icy);
		}
	} else if (!strncmp(target, "/art/", 5)) {
		/* one album picture, fetched from the picture server over plain HTTP and passed on as it is */
		char key[420], head[160];
		buf_t pic = { 0 };
		char *dot;
		int n, had = 0;

		snprintf(key, sizeof key, "%s", target + 5);
		dot = strrchr(key, '.');
		if (dot && !strcmp(dot, ".jpg"))
			*dot = 0;
		if (!strncmp(key, "show/", 5)) {
			/*
			 * /art/show/<channel id>.jpg: the picture of the channel's current show, used as the station's
			 * own picture. The screen asks for it the moment a channel is chosen, seconds before the stream
			 * is asked for, so the channel is named to the titles thread here and the answer waits up to
			 * 8 s for its list to be read.
			 */
			char id[160] = "", guid[160] = "", name[160] = "", address[320] = "";
			int i;

			if (strspn(key + 5, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_") == strlen(key + 5) &&
			    key[5] && lookup_channel(key + 5, id, guid, name, sizeof id) == 0 && strlen(guid) < sizeof want_guid) {
				for (i = 0; i < 40 && !address[0]; i++) {
					pthread_mutex_lock(&np_lock);
					if (np_cuts && !strcmp(np_channel, id) && np_cuts->show_art[0]) {
						snprintf(address, sizeof address, "%s", np_cuts->show_art);
					} else if (strcmp(want_id, id) && (i == 0 || !want_id[0])) {
						snprintf(want_id, sizeof want_id, "%s", id);
						snprintf(want_guid, sizeof want_guid, "%s", guid);
						want_ahead_ms = now_ms();
					}
					pthread_mutex_unlock(&np_lock);
					if (!address[0])
						mbedtls_net_usleep(200000);
				}
			}
			if (!art_key_of(address, key, sizeof key)) {
				key[0] = 0;
				logline("the show's picture asked for %s, none to give", id[0] ? id : "an unknown channel");
			}
		} else if (!strncmp(key, "now/", 4)) {
			/* /art/now/<title in hex>.jpg: the picture of the kept song with that title (the newest such) */
			char named[TITLE_HEX_BYTES + 8], text[200], address[320] = "";
			int i, named_len = strlen(key + 4) <= 2 * TITLE_HEX_BYTES ? hex_text(key + 4, named, sizeof named) : -1;
			long long newest = 0;

			pthread_mutex_lock(&np_lock);
			for (i = 0; named_len > 0 && np_cuts && i < np_cuts->count; i++) {
				cut_text(&np_cuts->item[i], text, sizeof text);
				if (text[0] && np_cuts->item[i].art[0] && np_cuts->item[i].start_ms >= newest &&
				    title_matches(text, named, named_len)) {
					newest = np_cuts->item[i].start_ms;
					snprintf(address, sizeof address, "%s", np_cuts->item[i].art);
				}
			}
			/* no song has that title: it may be the show's name, sent while no song plays */
			if (!address[0] && named_len > 0 && np_cuts && np_cuts->show[0] && title_matches(np_cuts->show, named, named_len))
				snprintf(address, sizeof address, "%s", np_cuts->show_art);
			pthread_mutex_unlock(&np_lock);
			if (!art_key_of(address, key, sizeof key)) {
				key[0] = 0;
				logline("picture asked for by title, no kept song has it");
			}
		}
		if (key[0] && strlen(key) < 400 &&
		    strspn(key, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_=") == strlen(key) &&
		    art_get(key, &pic, &had) == 0) {
			n = snprintf(head, sizeof head, "HTTP/1.0 200 OK\r\nContent-Type: image/jpeg\r\nContent-Length: %u\r\n"
				     "Connection: close\r\n\r\n", (unsigned)pic.len);
			if (send_all(client, (const unsigned char *)head, (size_t)n) == 0)
				send_all(client, pic.data, pic.len);
			logline("picture given to the screen: %u bytes, %s", (unsigned)pic.len, had ? "from memory" : "fetched now");
		} else {
			send_text(client, 502, "Bad Gateway", "text/plain", "no picture\n");
		}
		buf_free(&pic);
	} else if (!strncmp(target, "/debug/title/", 13)) {
		/* measurements: /debug/title/<text> sends that title with the next segment; /debug/title/ alone ends it */
		url_decode(target + 13, want, sizeof want);
		snprintf(test_title, sizeof test_title, "%s", !strcmp(want, "-") ? "" : want);
		test_title_on = want[0] != 0;
		send_text(client, 200, "OK", "text/plain", test_title_on ? "title set\n" : "titles from the list\n");
	} else if (!strncmp(target, "/debug/bitrate/", 15)) {
		/* measurements: the bitrate of streams started from now on (256, 96, 64 or 32) */
		int b = atoi(target + 15);

		if (b == 256 || b == 96 || b == 64 || b == 32)
			serve_bitrate = b;
		send_text(client, 200, "OK", "text/plain", b == serve_bitrate ? "bitrate set\n" : "256, 96, 64 or 32\n");
	} else if (!strncmp(target, "/debug/renew/", 13)) {
		/* measurements: a session is renewed once it is this many seconds old (30 at least; anything less, 25 minutes) */
		int sec = atoi(target + 13);

		renew_after_s = sec >= 30 ? sec : RENEW_AFTER_S;
		send_text(client, 200, "OK", "text/plain", renew_after_s == RENEW_AFTER_S ? "renewal at 25 minutes\n" :
			  "renewal age set\n");
	} else if (!strncmp(target, "/debug/timing/", 14)) {
		/* measurements: 1 writes a timing line for every request (as --timing does), 0 stops it */
		timing_on = atoi(target + 14) != 0;
		send_text(client, 200, "OK", "text/plain", timing_on ? "timing on\n" : "timing off\n");
	} else if (!strncmp(target, "/debug/split/", 13)) {
		/* measurements: 0 renews in one go, anything else splits the renewal over two segments (the default) */
		renew_split = atoi(target + 13) != 0;
		send_text(client, 200, "OK", "text/plain", renew_split ? "renewal split\n" : "renewal in one go\n");
	} else if (!strncmp(target, "/debug/keptwait/", 16)) {
		/* measurements: how long a kept connection may stay silent, in ms (1000 to 12000; anything else, the default) */
		int ms = atoi(target + 16);

		kept_wait_ms = ms >= 1000 && ms <= 12000 ? (unsigned)ms : KEPT_WAIT_MS;
		send_text(client, 200, "OK", "text/plain", kept_wait_ms == KEPT_WAIT_MS ? "kept wait default\n" : "kept wait set\n");
	} else if (!strcmp(target, "/debug/silent/1")) {
		/* measurements: the next wait for a reply on a kept connection is treated as silence */
		kept_silent_once = 1;
		send_text(client, 200, "OK", "text/plain", "next kept reply silent\n");
	} else if (!strncmp(target, "/debug/look/", 12)) {
		test_look_off = !strcmp(target + 12, "off");
		send_text(client, 200, "OK", "text/plain", test_look_off ? "list reads off\n" : "list reads on\n");
	} else if (!strcmp(target, "/nowplaying")) {
		static char asked_before[300], last_said[300];
		char body[900];
		time_t now = time(NULL);

		pthread_mutex_lock(&np_lock);
		snprintf(body, sizeof body,
			 "title=%s\nart=%s\nmarkers_channel=%s\nmarkers_kept=%d\nmarkers_in_answer=%d\nmarkers_age_seconds=%ld\n"
			 "marker_reads=%lld\nmarker_failures=%lld\nmarker_answer_bytes=%lld\nclock_from=%s\nclock_offset_ms=%lld\n"
			 "heard_behind_now_ms=%lld\nheld_by_player_ms=%ld\nmarker_listed_late_s=%ld\n",
			 np_title, np_art, np_channel, np_cuts ? np_cuts->count : 0, np_cuts ? np_cuts->seen : 0,
			 np_fetched ? (long)(now - np_fetched) : -1L, np_reads, np_failures, np_bytes, np_clock_from, np_clock_offset,
			 np_heard_ms ? wall_ms() - np_heard_ms : -1LL, np_held_ms, np_listed_late);
		pthread_mutex_unlock(&np_lock);
		if (strcmp(body, asked_before)) { /* said once per change, not at every question */
			char first[240];

			snprintf(asked_before, sizeof asked_before, "%.*s", (int)(strcspn(body, "\n") + 30), body);
			snprintf(first, sizeof first, "%.*s", (int)strcspn(body, "\n"), body);
			if (strncmp(asked_before, last_said, sizeof last_said - 1)) {
				snprintf(last_said, sizeof last_said, "%s", asked_before);
				logline("asked what is playing: %s; picture %s", first, strstr(body, "\nart=http") ? "named" : "none");
			}
		}
		send_text(client, 200, "OK", "text/plain; charset=utf-8", body);
	} else if (!strncmp(target, "/debug/playlist/", 16)) {
		/* the start and the end of one channel's segment list, as the stream host sends it; for study */
		stream_info *s = calloc(1, sizeof *s);
		char *path = malloc(4096);
		buf_t text = { 0 }, out = { 0 };
		http_result res;

		url_decode(target + 16, want, sizeof want);
		pthread_mutex_lock(&net_lock);
		if (s && path && ensure_channels(0) == 0 && lookup_channel(want, s->id, s->guid, s->name, sizeof s->id) == 0 &&
		    open_stream(s) == 0) {
			snprintf(path, 4096, "%s%s", s->variant_path, s->query);
			https("GET", LIVE_HOST, path, NULL, NULL, 0, body_to_buf, &text, &res);
		}
		pthread_mutex_unlock(&net_lock);
		if (text.data && text.len > 1600) {
			buf_add(&out, text.data, 700);
			buf_add(&out, "\n[...]\n", 7);
			buf_add(&out, text.data + text.len - 900, 900);
		} else if (text.data) {
			buf_add(&out, text.data, text.len);
		}
		if (out.data && buf_add(&out, "", 1) == 0)
			send_text(client, 200, "OK", "text/plain", (const char *)out.data);
		else
			send_text(client, 502, "Bad Gateway", "text/plain", "no segment list for that channel\n");
		buf_free(&text);
		buf_free(&out);
		free(s);
		free(path);
	} else if (!strcmp(target, "/channels")) {
		char file[500];

		pthread_mutex_lock(&net_lock);
		ensure_channels(0);
		pthread_mutex_unlock(&net_lock);
		channels_path(file, sizeof file, "");
		serve_file(client, file, "text/tab-separated-values; charset=utf-8");
	} else if (!strncmp(target, "/debug/tune/", 12)) {
		/* the service's raw answer about one channel (what is playing, stream entries); for study, no secrets in it */
		stream_info *s = calloc(1, sizeof *s);
		char *path = malloc(2048), eid[400], eguid[400], stamp[48];
		buf_t raw = { 0 };
		http_result res;
		time_t now = time(NULL);

		url_decode(target + 12, want, sizeof want);
		pthread_mutex_lock(&net_lock);
		if (s && path && ensure_channels(0) == 0 && lookup_channel(want, s->id, s->guid, s->name, sizeof s->id) == 0) {
			url_encode(s->id, eid, sizeof eid);
			url_encode(s->guid, eguid, sizeof eguid);
			strftime(stamp, sizeof stamp, "%Y-%m-%dT%H%%3A%M%%3A%S.000Z", gmtime(&now));
			snprintf(path, 2048,
				 API_BASE "tune/now-playing-live?assetGUID=%s&ccRequestType=AUDIO_VIDEO&channelId=%s"
				 "&hls_output_mode=custom&marker_mode=all_separate_cue_points&result-template=web&time=%lld000"
				 "&timestamp=%s", eguid, eid, (long long)now, stamp);
			https("GET", API_HOST, path, NULL, NULL, 1, body_to_buf, &raw, &res);
		}
		pthread_mutex_unlock(&net_lock);
		if (raw.data) {
			char head[160];
			int n = snprintf(head, sizeof head, "HTTP/1.0 200 OK\r\nContent-Type: application/json\r\nContent-Length: %u\r\n"
					 "Connection: close\r\n\r\n", (unsigned)raw.len);

			if (send_all(client, (const unsigned char *)head, (size_t)n) == 0)
				send_all(client, raw.data, raw.len);
		} else {
			send_text(client, 502, "Bad Gateway", "text/plain", "no answer for that channel\n");
		}
		buf_free(&raw);
		free(s);
		free(path);
	} else if (!strcmp(target, "/signin")) {
		/* try the stored sign-in now (the applet asks this when the status says not signed in) */
		int ok;

		pthread_mutex_lock(&net_lock);
		ok = cookie_has_prefix("SXMAUTH") || do_sign_in() == 0;
		if (ok)
			ensure_channels(0);
		pthread_mutex_unlock(&net_lock);
		send_text(client, 200, "OK", "text/plain", ok ? "account=ok\n" : !strcmp(st_account, "refused") ?
			  "account=refused\n" : !strcmp(st_account, "none") ? "account=none\n" : "account=unreachable\n");
	} else if (!strcmp(target, "/quit")) {
		send_text(client, 200, "OK", "text/plain", "stopping\n");
		mbedtls_net_free(client);
		logline("quit asked");
		exit(0);
	} else if (!strcmp(target, "/status")) {
		char body[1800];
		time_t now = time(NULL);

		pthread_mutex_lock(&state_lock);
		snprintf(body, sizeof body,
			 "version=" SXM_VERSION "\n"
			 "built=" SXM_DATE "\n"
			 "new_connections=%lld\nhandshake_ms=%lld\nresume=%d\n"
			 "signed_in=%d\naccount=%s\nsign_ins=%d\nsession_seconds=%ld\nrenew_after=%d\nrenew_split=%d\nrenew_stage=%d\n"
			 "channels=%d\nplaying=%s\nplaying_seconds=%ld\nsegments=%lld\nbytes=%lld\n"
			 "seconds_since_segment=%ld\ntunes=%d\nbitrate=%d\nfull_playlist_bytes=%lld\ntail_reads=%lld\n"
			 "tail_bytes=%lld\nsegment_requests=%lld\non_kept_connection=%lld\nfull_playlist_reads=%lld\n"
			 "segments_by_name=%lld\nname_misses=%lld\nby_name=%s\nname_prev=%s\nname_last=%s\nresync_steps=%s\nerror=%s\n",
			 hs_count, hs_ms, resume_on,
			 cookie_has_prefix("SXMAUTH"), st_account, st_signins,
			 session_opened ? (long)(now - session_opened) : -1L, renew_after_s, renew_split, renew_stage, st_channels,
			 st_channel,
			 st_channel[0] ? (long)(now - st_started) : 0L, st_segments, st_bytes,
			 st_last_segment ? (long)(now - st_last_segment) : -1L, st_retunes, serve_bitrate, st_playlist_bytes,
			 st_tail_reads, st_tail_bytes, st_requests, st_reused, st_playlist_reads, st_predicted, st_misses,
			 st_by_name, st_name_prev, st_name_last, st_resync, st_error);
		pthread_mutex_unlock(&state_lock);
		send_text(client, 200, "OK", "text/plain; charset=utf-8", body);
#ifndef _WIN32
	} else if (!strcmp(target, "/reload")) {
		/*
		 * Start the program file again in this same process, with the same arguments: a newer build put
		 * at the same path takes over without the sign-in being typed again. The sign-in crosses in the
		 * process's own environment, which only root can read, and is taken out of it at once on arrival.
		 */
		send_text(client, 200, "OK", "text/plain", "reloading\n");
		mbedtls_net_free(client);
		logline("reload asked: starting %s again", serve_argv[0]);
		stream_generation++;
		pthread_mutex_lock(&net_lock);
		mbedtls_net_free(&serve_listener);
		setenv("SXM_USER", acct_user, 1);
		setenv("SXM_PASS", acct_pass, 1);
		execv(serve_argv[0], serve_argv);
		logline("reload failed: cannot start %s", serve_argv[0]);
		exit(1);
#endif
	} else {
		send_text(client, 404, "Not Found", "text/plain", "/stream/<channel>.aac, /channels, /status, /nowplaying, /reload\n");
	}
	mbedtls_net_free(client);
	free(client);
	return NULL;
}

static int run_serve(const char *ca_file, const char *key_b64, const char *port, const char *account_file, int ask)
{
	size_t key_len = 0;
	int rc;

	if (mbedtls_base64_decode(stream_key, sizeof stream_key, &key_len, (const unsigned char *)key_b64, strlen(key_b64)) ||
	    key_len != 16) {
		logline("the stream key given is not 16 bytes");
		return 2;
	}
	logline("starting: reading the CA certificates");
	rc = tls_setup(ca_file);
	if (rc) {
		logline("TLS set-up failed with %s (-0x%04x)", ca_file, (unsigned)-rc);
		return 2;
	}
	logline("certificates read; ready for the sign-in");
	if (account_file) {
		FILE *f = fopen(account_file, "r");

		if (f) {
			if (fgets(acct_user, sizeof acct_user, f))
				acct_user[strcspn(acct_user, "\r\n")] = 0;
			if (fgets(acct_pass, sizeof acct_pass, f))
				acct_pass[strcspn(acct_pass, "\r\n")] = 0;
			fclose(f);
		}
	}
#ifndef _WIN32
	if (getenv("SXM_USER") && getenv("SXM_PASS")) { /* handed over by a reload */
		char *eu = getenv("SXM_USER"), *ep = getenv("SXM_PASS");

		snprintf(acct_user, sizeof acct_user, "%s", eu);
		snprintf(acct_pass, sizeof acct_pass, "%s", ep);
		/* wipe the bytes themselves: unsetenv alone leaves them readable in /proc/<pid>/environ */
		memset(eu, 0, strlen(eu));
		memset(ep, 0, strlen(ep));
		unsetenv("SXM_USER");
		unsetenv("SXM_PASS");
		logline("sign-in taken over from the build before this one");
	}
#endif
	if (ask && !acct_user[0]) {
		read_line("SiriusXM username or e-mail: ", acct_user, sizeof acct_user, 0);
		read_line("SiriusXM password (not shown, not stored): ", acct_pass, sizeof acct_pass, 1);
	}
	snprintf(art_prefix, sizeof art_prefix, "http://127.0.0.1:%s/art/", port);
	art_suffix = ".jpg";
	mbedtls_net_init(&serve_listener);
	rc = mbedtls_net_bind(&serve_listener, "127.0.0.1", port, MBEDTLS_NET_PROTO_TCP);
	if (rc) {
		logline("cannot listen on 127.0.0.1:%s (-0x%04x)", port, (unsigned)-rc);
		return 2;
	}
	logline("version " SXM_VERSION ": listening on 127.0.0.1:%s, %dk, state in %s", port, serve_bitrate, state_dir);
	lower_this_thread(5); /* this thread and every one it starts: below the player */
	audio_first();
	{
		pthread_attr_t t_attr;
		pthread_t titles;

		pthread_attr_init(&t_attr);
		pthread_attr_setstacksize(&t_attr, 256 * 1024);
		pthread_attr_setdetachstate(&t_attr, PTHREAD_CREATE_DETACHED);
		pthread_create(&titles, &t_attr, titles_thread, NULL);
		pthread_attr_destroy(&t_attr);
	}
	/*
	 * No sign-in at start: sign in when SiriusXM is used, not at every boot. The applet
	 * asks for it when its menu is opened (/signin), and a stream asked for without one (a preset, a resumed
	 * station) signs in first.
	 */
	if (acct_user[0])
		st_account = "untried";
	for (;;) {
		mbedtls_net_context *client = malloc(sizeof *client);
		pthread_attr_t attr;
		pthread_t thread;

		if (!client)
			return 1;
		mbedtls_net_init(client);
		rc = mbedtls_net_accept(&serve_listener, client, NULL, 0, NULL);
		if (rc) {
			free(client);
			logline("accept failed (-0x%04x)", (unsigned)-rc);
			mbedtls_net_usleep(500000);
			continue;
		}
		pthread_attr_init(&attr);
		pthread_attr_setstacksize(&attr, 256 * 1024);
		pthread_attr_setdetachstate(&attr, PTHREAD_CREATE_DETACHED);
		if (pthread_create(&thread, &attr, client_thread, client)) {
			mbedtls_net_free(client);
			free(client);
		}
		pthread_attr_destroy(&attr);
	}
}

/* ---------------------------------------------------------------- main */

int main(int argc, char **argv)
{
	const char *ca = NULL, *key = NULL, *out = ".", *channel = NULL, *port = "17890", *account = NULL;
	int check = 0, selftest = 0, serve = 0, ask = 0, bitrate = 64, seconds = 60, i;

	for (i = 1; i < argc; i++) {
		if (!strcmp(argv[i], "--check"))
			check = 1;
		else if (!strcmp(argv[i], "--selftest"))
			selftest = 1;
		else if (!strcmp(argv[i], "--serve"))
			serve = 1;
		else if (!strcmp(argv[i], "--ask"))
			ask = 1;
		else if (!strcmp(argv[i], "--timing"))
			timing_on = 1;
		else if (!strcmp(argv[i], "--resume"))
			resume_on = 1;
		else if (!strcmp(argv[i], "--no-resume"))
			resume_on = 0;
		else if (!strcmp(argv[i], "--port") && i + 1 < argc)
			port = argv[++i];
		else if (!strcmp(argv[i], "--account") && i + 1 < argc)
			account = argv[++i];
		else if (!strcmp(argv[i], "--state") && i + 1 < argc)
			snprintf(state_dir, sizeof state_dir, "%s", argv[++i]);
		else if (!strcmp(argv[i], "--ca") && i + 1 < argc)
			ca = argv[++i];
		else if (!strcmp(argv[i], "--key-file") && i + 1 < argc) {
			static char from_file[64];
			FILE *f = fopen(argv[++i], "r");

			if (f) {
				if (fgets(from_file, sizeof from_file, f)) {
					from_file[strcspn(from_file, "\r\n \t")] = 0;
					key = from_file;
				}
				fclose(f);
			}
		} else if (!strcmp(argv[i], "--key-b64") && i + 1 < argc)
			key = argv[++i];
		else if (!strcmp(argv[i], "--out") && i + 1 < argc)
			out = argv[++i];
		else if (!strcmp(argv[i], "--channel") && i + 1 < argc)
			channel = argv[++i];
		else if (!strcmp(argv[i], "--bitrate") && i + 1 < argc)
			bitrate = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--seconds") && i + 1 < argc)
			seconds = atoi(argv[++i]);
	}
	if (check) {
		int rc = run_check(ca);

		return rc == 0 ? 0 : rc < 0 ? 3 : 1; /* 3: the offline checks passed, the two online ones did not run */
	}
#ifdef SXM_KEY_B64
	/* the build can carry the stream constant (taken from the public reference client at build time) */
	if (!key)
		key = SXM_KEY_B64;
#endif
	if (selftest && ca && key)
		return run_selftest(ca, key, out, channel, bitrate, seconds);
	if (serve && ca && key) {
		if (!state_dir[0])
			snprintf(state_dir, sizeof state_dir, ".");
		serve_bitrate = bitrate;
		serve_argv = argv;
		return run_serve(ca, key, port, account, ask);
	}
	fprintf(stderr, "usage: sxmrelay --check --ca <cacert.pem>\n"
			"       sxmrelay --serve --ca <cacert.pem> --key-b64 <key> --state <dir> [--port 17890] [--bitrate N]\n"
			"                [--account <file: user line, password line>] [--ask]\n"
			"       sxmrelay --selftest --ca <cacert.pem> --key-b64 <key> --out <dir> [--channel <name|id|number>]\n"
			"                [--bitrate 256|96|64|32] [--seconds N]\n");
	return 2;
}
