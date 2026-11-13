/* pdrelay.c - native Pandora helper for the radio: the device interface's partner and listener sign-in, its Blowfish request cipher, the listener's stations and each station's track list, served to the applet on 127.0.0.1 */
/*
 * What it talks to: https://tuner.pandora.com/services/json/. Every song is asked for
 * with its plain MP3 address (128 kbit/s, plain http), which the radio's player fetches by itself; no audio passes
 * through this helper.
 *
 * What the applet asks (GET on the loopback port, JSON answers; an "error" field on a refusal):
 *   /account                       whether a listener is signed in, and the account's limits
 *   /signin                        signs in with the name and password left in the sign-in file (removed as read)
 *   /signout                       forgets the listener
 *   /stations                      the listener's stations, Shuffle first
 *   /next?station=<token>[&end=Skip&last=<tid>]   the next item of that station: a song or an advert, with its
 *                                  address and a "tid" that names it in the calls below
 *   /search?q=<text>               artists, songs and genre stations found, best first, each with a token
 *   /create?token=<token>          a station made from a found item, in the listener's account; its token and name
 *   /genres, /genre?i=<index>      Pandora's genre categories; the ready-made stations of one, each with a token
 *   /modes?station=<token>         the modes that station offers, and which one is set
 *   /mode?station=<token>&id=<n>   one of them set, and read back
 *   /delete?station=<token>    a station removed from the listener's account (never Shuffle)
 *   /rate?tid=<tid>&positive=1|0 thumb up or down for that song (the one handed out last, or the one before)
 *   /tired?tid=<tid>               "I'm tired of this song" for that song
 * A refusal is answered 200 with {"error": word or text, "code": Pandora's code}; the words the applet knows are
 * "signin" (no listener is signed in), "wrong" (name or password), "skiplimit" and "adskip".
 *
 * Kept on the radio: never the password. What stands in for it is whichever of the service's own two forms it
 * gives: an access token with the listener's id, or a device id linked to the account. Nothing of either is logged.
 * The partner identity and the cipher's tables are not in this file: build.py writes them into generated headers.
 */
#include <ctype.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#ifndef _WIN32
#include <errno.h>
#include <netdb.h>
#include <strings.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <unistd.h>
#else
#include <conio.h>
#endif

#include "mbedtls/ctr_drbg.h"
#include "mbedtls/entropy.h"
#include "mbedtls/net_sockets.h"
#include "mbedtls/platform.h"
#include "mbedtls/ssl.h"
#include "mbedtls/x509_crt.h"
#include "psa/crypto.h"

#include "pd_tables.h"          /* BF_P[18], BF_S[4][256]: Blowfish's starting tables (the digits of pi) */
#include "pd_partner.h"         /* PD_USER, PD_PASS, PD_MODEL, PD_VERSION, PD_ENC_KEY, PD_DEC_KEY */

#define API_HOST "tuner.pandora.com"
#define AGENT "pithos"
#define TEXT 512
#define TOKEN 2048
#define URL_SIZE 4096
#define MAX_STATIONS 260
#define MAX_QUEUE 12
#define MAX_SKIPS 64
/* a track list's addresses are not used when older than this */
static int g_queue_age = 1800;
/* Adverts are never played: Pandora gives their sound only as AAC+ in MP4, this radio's costliest form. Each is
   taken and reported as Pandora's own clients report one (ad.getAdMetadata, ad.registerAd), then dropped, and the
   next song follows at once; the service is satisfied and no playback resources are spent.
   "--no-adverts" passes them over without either call. */
static int g_adverts = 1;
static int g_play_adverts = 0;

/* ------------------------------------------------------------------------------------------------ text */

typedef struct {
	unsigned char *data;
	size_t len, cap;
} buf_t;

static void buf_free(buf_t *b)
{
	if (b->data)
		memset(b->data, 0, b->cap);
	free(b->data);
	memset(b, 0, sizeof *b);
}

static int buf_add(buf_t *b, const void *data, size_t len)
{
	if (b->len + len + 1 > b->cap) {
		size_t cap = b->cap ? b->cap : 4096;
		unsigned char *next;
		while (cap < b->len + len + 1)
			cap *= 2;
		next = realloc(b->data, cap);
		if (!next)
			return -1;
		b->data = next;
		b->cap = cap;
	}
	memcpy(b->data + b->len, data, len);
	b->len += len;
	b->data[b->len] = 0;
	return 0;
}

static int buf_puts(buf_t *b, const char *text)
{
	return buf_add(b, text, strlen(text));
}

static int buf_printf(buf_t *b, const char *fmt, ...)
{
	char text[2048];
	va_list ap;
	int n;
	va_start(ap, fmt);
	n = vsnprintf(text, sizeof text, fmt, ap);
	va_end(ap);
	if (n < 0 || (size_t)n >= sizeof text)
		return -1;
	return buf_add(b, text, (size_t)n);
}

static void copy_text(char *out, size_t size, const char *in, size_t len)
{
	if (!size)
		return;
	if (len >= size)
		len = size - 1;
	memcpy(out, in, len);
	out[len] = 0;
}

static int hex_value(char c)
{
	if (c >= '0' && c <= '9')
		return c - '0';
	c = (char)tolower((unsigned char)c);
	return c >= 'a' && c <= 'f' ? c - 'a' + 10 : -1;
}

static int buf_url(buf_t *b, const char *in)
{
	static const char hex[] = "0123456789ABCDEF";
	for (; *in; in++) {
		unsigned char c = (unsigned char)*in;
		char part[4];
		if (isalnum(c) || c == '-' || c == '_' || c == '.' || c == '~') {
			part[0] = (char)c;
			part[1] = 0;
		} else {
			part[0] = '%';
			part[1] = hex[c >> 4];
			part[2] = hex[c & 15];
			part[3] = 0;
		}
		if (buf_puts(b, part))
			return -1;
	}
	return 0;
}

static int url_decode(const char *in, char *out, size_t size)
{
	size_t n = 0;
	while (*in) {
		char c = *in++;
		if (c == '%' && hex_value(in[0]) >= 0 && hex_value(in[1]) >= 0) {
			c = (char)((hex_value(in[0]) << 4) | hex_value(in[1]));
			in += 2;
		} else if (c == '+') {
			c = ' ';
		}
		if (n + 2 > size)
			return -1;
		out[n++] = c;
	}
	out[n] = 0;
	return 0;
}

/* a text as the inside of a JSON string */
static int buf_json(buf_t *b, const char *in)
{
	for (; in && *in; in++) {
		unsigned char c = (unsigned char)*in;
		char part[8];
		if (c == '"' || c == '\\') {
			part[0] = '\\';
			part[1] = (char)c;
			part[2] = 0;
		} else if (c == '\n') {
			strcpy(part, "\\n");
		} else if (c == '\r') {
			strcpy(part, "\\r");
		} else if (c == '\t') {
			strcpy(part, "\\t");
		} else if (c < 32) {
			snprintf(part, sizeof part, "\\u%04x", c);
		} else {
			part[0] = (char)c;
			part[1] = 0;
		}
		if (buf_puts(b, part))
			return -1;
	}
	return 0;
}

/* "name":"value" with the value escaped; `more` adds the comma */
static int buf_field(buf_t *b, const char *name, const char *value, int more)
{
	return (buf_printf(b, "\"%s\":\"", name) || buf_json(b, value) || buf_puts(b, more ? "\"," : "\"")) ? -1 : 0;
}

/* ------------------------------------------------------------------------------------------------ JSON, read */

static const char *ws(const char *p)
{
	while (*p == ' ' || *p == '\t' || *p == '\n' || *p == '\r')
		p++;
	return p;
}

static const char *skip_string(const char *p)
{
	p++;
	while (*p && *p != '"') {
		if (*p == '\\' && p[1])
			p++;
		p++;
	}
	return *p ? p + 1 : p;
}

static const char *skip_value(const char *p)
{
	p = ws(p);
	if (*p == '"')
		return skip_string(p);
	if (*p == '{' || *p == '[') {
		int depth = 0;
		while (*p) {
			if (*p == '"') {
				p = skip_string(p);
				continue;
			}
			if (*p == '{' || *p == '[')
				depth++;
			else if (*p == '}' || *p == ']')
				depth--;
			p++;
			if (!depth)
				break;
		}
		return p;
	}
	while (*p && *p != ',' && *p != '}' && *p != ']' && !isspace((unsigned char)*p))
		p++;
	return p;
}

/* the value of a member of the object at `obj` (its own members only, not those of objects inside it) */
static const char *obj_get(const char *obj, const char *key)
{
	const char *p;
	size_t klen = strlen(key);
	if (!obj)
		return NULL;
	p = ws(obj);
	if (*p != '{')
		return NULL;
	p = ws(p + 1);
	while (*p == '"') {
		const char *k = p + 1, *kend = skip_string(p);
		size_t len = (size_t)(kend - 1 - k);
		p = ws(kend);
		if (*p != ':')
			return NULL;
		p = ws(p + 1);
		if (len == klen && !memcmp(k, key, klen))
			return p;
		p = ws(skip_value(p));
		if (*p != ',')
			return NULL;
		p = ws(p + 1);
	}
	return NULL;
}

static const char *arr_first(const char *arr)
{
	const char *p;
	if (!arr)
		return NULL;
	p = ws(arr);
	if (*p != '[')
		return NULL;
	p = ws(p + 1);
	return *p == ']' || !*p ? NULL : p;
}

static const char *arr_next(const char *element)
{
	const char *p = ws(skip_value(element));
	return *p == ',' ? ws(p + 1) : NULL;
}

static size_t utf8_put(char *out, unsigned long cp)
{
	if (cp < 0x80) {
		out[0] = (char)cp;
		return 1;
	}
	if (cp < 0x800) {
		out[0] = (char)(0xC0 | (cp >> 6));
		out[1] = (char)(0x80 | (cp & 63));
		return 2;
	}
	if (cp < 0x10000) {
		out[0] = (char)(0xE0 | (cp >> 12));
		out[1] = (char)(0x80 | ((cp >> 6) & 63));
		out[2] = (char)(0x80 | (cp & 63));
		return 3;
	}
	out[0] = (char)(0xF0 | (cp >> 18));
	out[1] = (char)(0x80 | ((cp >> 12) & 63));
	out[2] = (char)(0x80 | ((cp >> 6) & 63));
	out[3] = (char)(0x80 | (cp & 63));
	return 4;
}

static int hex4(const char *p, unsigned long *value)
{
	int i;
	*value = 0;
	for (i = 0; i < 4; i++) {
		int v = hex_value(p[i]);
		if (v < 0)
			return -1;
		*value = (*value << 4) | (unsigned long)v;
	}
	return 0;
}

/* a value as text: a string decoded (escapes, \u with pairs, to UTF-8), a number or word as written; null and
   a missing value give "" and -1 */
static int val_text(const char *v, char *out, size_t size)
{
	size_t n = 0;
	out[0] = 0;
	if (!v)
		return -1;
	v = ws(v);
	if (*v != '"') {
		const char *end = skip_value(v);
		if (*v == '{' || *v == '[' || !strncmp(v, "null", 4))
			return -1;
		copy_text(out, size, v, (size_t)(end - v));
		return 0;
	}
	v++;
	while (*v && *v != '"') {
		char piece[4];
		size_t len = 1;
		piece[0] = *v;
		if (*v == '\\' && v[1]) {
			v++;
			switch (*v) {
			case 'n': piece[0] = '\n'; break;
			case 'r': piece[0] = '\r'; break;
			case 't': piece[0] = '\t'; break;
			case 'b': piece[0] = '\b'; break;
			case 'f': piece[0] = '\f'; break;
			case 'u': {
				unsigned long cp, low;
				if (hex4(v + 1, &cp)) {
					piece[0] = '?';
					break;
				}
				v += 4;
				if (cp >= 0xD800 && cp < 0xDC00 && v[1] == '\\' && v[2] == 'u' && !hex4(v + 3, &low) &&
				    low >= 0xDC00 && low < 0xE000) {
					cp = 0x10000 + ((cp - 0xD800) << 10) + (low - 0xDC00);
					v += 6;
				}
				len = utf8_put(piece, cp);
				break;
			}
			default: piece[0] = *v; break;
			}
		}
		v++;
		if (n + len + 1 > size)
			break;
		memcpy(out + n, piece, len);
		n += len;
	}
	out[n] = 0;
	return 0;
}

static int val_true(const char *v)
{
	return v && !strncmp(ws(v), "true", 4);
}

static long val_long(const char *v, long otherwise)
{
	char text[32];
	if (val_text(v, text, sizeof text) || !(isdigit((unsigned char)text[0]) || text[0] == '-'))
		return otherwise;
	return atol(text);
}

/* ------------------------------------------------------------------------------------------------ the cipher */

typedef struct {
	uint32_t P[18], S[4][256];
} bf_t;

static uint32_t bf_f(const bf_t *b, uint32_t x)
{
	return ((b->S[0][x >> 24] + b->S[1][(x >> 16) & 255]) ^ b->S[2][(x >> 8) & 255]) + b->S[3][x & 255];
}

static void bf_enc(const bf_t *b, uint32_t *l, uint32_t *r)
{
	uint32_t L = *l, R = *r, t;
	int i;
	for (i = 0; i < 16; i++) {
		L ^= b->P[i];
		R ^= bf_f(b, L);
		t = L;
		L = R;
		R = t;
	}
	t = L;
	L = R;
	R = t;
	R ^= b->P[16];
	L ^= b->P[17];
	*l = L;
	*r = R;
}

static void bf_dec(const bf_t *b, uint32_t *l, uint32_t *r)
{
	uint32_t L = *l, R = *r, t;
	int i;
	for (i = 17; i > 1; i--) {
		L ^= b->P[i];
		R ^= bf_f(b, L);
		t = L;
		L = R;
		R = t;
	}
	t = L;
	L = R;
	R = t;
	R ^= b->P[1];
	L ^= b->P[0];
	*l = L;
	*r = R;
}

static void bf_init(bf_t *b, const unsigned char *key, size_t len)
{
	uint32_t L = 0, R = 0;
	size_t j = 0;
	int i, s;
	memcpy(b->P, BF_P, sizeof b->P);
	memcpy(b->S, BF_S, sizeof b->S);
	for (i = 0; i < 18; i++) {
		uint32_t data = 0;
		int k;
		for (k = 0; k < 4; k++) {
			data = (data << 8) | key[j];
			j = (j + 1) % len;
		}
		b->P[i] ^= data;
	}
	for (i = 0; i < 18; i += 2) {
		bf_enc(b, &L, &R);
		b->P[i] = L;
		b->P[i + 1] = R;
	}
	for (s = 0; s < 4; s++)
		for (i = 0; i < 256; i += 2) {
			bf_enc(b, &L, &R);
			b->S[s][i] = L;
			b->S[s][i + 1] = R;
		}
}

static bf_t g_enc, g_dec;

/* a request's body: each 8 bytes (the last filled with zeros) enciphered and written as 16 hex digits */
static int bf_hex(const bf_t *b, const unsigned char *in, size_t len, buf_t *out)
{
	size_t at;
	for (at = 0; at < len; at += 8) {
		unsigned char block[8] = { 0 };
		uint32_t L, R;
		char text[17];
		memcpy(block, in + at, len - at < 8 ? len - at : 8);
		L = (uint32_t)block[0] << 24 | (uint32_t)block[1] << 16 | (uint32_t)block[2] << 8 | block[3];
		R = (uint32_t)block[4] << 24 | (uint32_t)block[5] << 16 | (uint32_t)block[6] << 8 | block[7];
		bf_enc(b, &L, &R);
		snprintf(text, sizeof text, "%08lx%08lx", (unsigned long)L, (unsigned long)R);
		if (buf_add(out, text, 16))
			return -1;
	}
	return 0;
}

/* hex digits deciphered to bytes; the count of bytes, or -1 */
static int bf_unhex(const bf_t *b, const char *hex, unsigned char *out, size_t size)
{
	size_t n = 0, len = strlen(hex);
	size_t at;
	if (len % 16)
		return -1;
	for (at = 0; at < len; at += 16) {
		uint32_t w[2] = { 0, 0 };
		int i;
		for (i = 0; i < 16; i++) {
			int v = hex_value(hex[at + (size_t)i]);
			if (v < 0)
				return -1;
			w[i / 8] = (w[i / 8] << 4) | (uint32_t)v;
		}
		bf_dec(b, &w[0], &w[1]);
		if (n + 8 > size)
			return -1;
		for (i = 0; i < 8; i++)
			out[n++] = (unsigned char)(w[i / 4] >> (24 - 8 * (i % 4)));
	}
	return (int)n;
}

/* ------------------------------------------------------------------------------------------------ HTTPS */

static mbedtls_entropy_context entropy;
static mbedtls_ctr_drbg_context drbg;
static mbedtls_x509_crt ca_chain;
static mbedtls_ssl_config tls_config;
static int tls_ready;

static int tls_setup(const char *ca_file)
{
	int rc;
#ifndef _WIN32
	mbedtls_platform_dev_random = "/dev/urandom";
#endif
	psa_crypto_init();
	mbedtls_entropy_init(&entropy);
	mbedtls_ctr_drbg_init(&drbg);
	mbedtls_x509_crt_init(&ca_chain);
	mbedtls_ssl_config_init(&tls_config);
	rc = mbedtls_ctr_drbg_seed(&drbg, mbedtls_entropy_func, &entropy, (const unsigned char *)"pdrelay", 7);
	if (rc)
		return rc;
	rc = mbedtls_x509_crt_parse_file(&ca_chain, ca_file);
	if (rc < 0)
		return rc;
	rc = mbedtls_ssl_config_defaults(&tls_config, MBEDTLS_SSL_IS_CLIENT, MBEDTLS_SSL_TRANSPORT_STREAM,
					 MBEDTLS_SSL_PRESET_DEFAULT);
	if (rc)
		return rc;
	mbedtls_ssl_conf_max_tls_version(&tls_config, MBEDTLS_SSL_VERSION_TLS1_2);
	mbedtls_ssl_conf_authmode(&tls_config, MBEDTLS_SSL_VERIFY_REQUIRED);
	mbedtls_ssl_conf_ca_chain(&tls_config, &ca_chain, NULL);
	mbedtls_ssl_conf_rng(&tls_config, mbedtls_ctr_drbg_random, &drbg);
	mbedtls_ssl_conf_read_timeout(&tls_config, 20000);
	tls_ready = 1;
	return 0;
}

static void parse_headers(char *headers, int *status, long long *length, int *chunked)
{
	char *line = headers, *next;
	*status = 0;
	*length = -1;
	*chunked = 0;
	for (; line && *line; line = next) {
		char *end = strstr(line, "\r\n");
		next = end ? end + 2 : NULL;
		if (end)
			*end = 0;
		if (!strncmp(line, "HTTP/", 5)) {
			char *space = strchr(line, ' ');
			*status = space ? atoi(space + 1) : 0;
		} else if (!strncasecmp(line, "Content-Length:", 15)) {
			*length = atoll(line + 15);
		} else if (!strncasecmp(line, "Transfer-Encoding:", 18) && strstr(line + 18, "chunked")) {
			*chunked = 1;
		}
	}
}

/* one POST over TLS; the reply's body in `out`. -1: the connection or TLS failed (tls_error holds mbedtls's code) */
static int tls_error;

/* A TCP connection that gives up after ms milliseconds.
   mbedtls_net_connect waits as long as the system does (minutes when a host does not answer), and this helper
   serves one request at a time, so every other request of the applet would wait behind it. */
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

static int https_post(const char *host, const char *path, const unsigned char *body, size_t body_len, buf_t *out,
		      int *status)
{
	mbedtls_net_context net;
	mbedtls_ssl_context ssl;
	buf_t request = { 0 };
	char *headers = NULL;
	unsigned char *io = NULL;
	size_t have = 0, header_cap = 32768, body_start = 0;
	long long left = -1;
	int rc = -1, result = -1, chunked = 0, done = 0, cstate = 0;
	size_t cleft = 0, csize_len = 0;
	char csize[24];
	*status = 0;
	tls_error = 0;
	if (!tls_ready)
		return -1;
	mbedtls_net_init(&net);
	mbedtls_ssl_init(&ssl);
	if (buf_printf(&request, "POST %s HTTP/1.1\r\nHost: %s\r\nUser-Agent: %s\r\n", path, host, AGENT) ||
	    buf_printf(&request, "Accept-Encoding: identity\r\nConnection: close\r\nContent-Type: text/plain\r\n"
		       "Content-Length: %u\r\n\r\n", (unsigned)body_len) ||
	    buf_add(&request, body, body_len))
		goto out;
	if ((rc = net_connect_deadline(&net, host, "443", CONNECT_MS)) != 0 ||
	    (rc = mbedtls_ssl_setup(&ssl, &tls_config)) != 0 || (rc = mbedtls_ssl_set_hostname(&ssl, host)) != 0) {
		tls_error = rc;
		goto out;
	}
	mbedtls_ssl_set_bio(&ssl, &net, mbedtls_net_send, mbedtls_net_recv, mbedtls_net_recv_timeout);
	while ((rc = mbedtls_ssl_handshake(&ssl)) != 0)
		if (rc != MBEDTLS_ERR_SSL_WANT_READ && rc != MBEDTLS_ERR_SSL_WANT_WRITE) {
			tls_error = rc;
			goto out;
		}
	for (have = 0; have < request.len;) {
		rc = mbedtls_ssl_write(&ssl, request.data + have, request.len - have);
		if (rc > 0)
			have += (size_t)rc;
		else if (rc != MBEDTLS_ERR_SSL_WANT_READ && rc != MBEDTLS_ERR_SSL_WANT_WRITE) {
			tls_error = rc;
			goto out;
		}
	}
	headers = malloc(header_cap + 1);
	io = malloc(16384);
	if (!headers || !io)
		goto out;
	have = 0;
	for (;;) {
		char *end;
		rc = mbedtls_ssl_read(&ssl, (unsigned char *)headers + have, header_cap - have);
		if (rc == MBEDTLS_ERR_SSL_WANT_READ || rc == MBEDTLS_ERR_SSL_WANT_WRITE)
			continue;
		if (rc <= 0) {
			tls_error = rc;
			goto out;
		}
		have += (size_t)rc;
		headers[have] = 0;
		end = strstr(headers, "\r\n\r\n");
		if (end) {
			body_start = (size_t)(end + 4 - headers);
			end[2] = 0;
			break;
		}
		if (have == header_cap)
			goto out;
	}
	parse_headers(headers, status, &left, &chunked);
	{
		const unsigned char *p = (const unsigned char *)headers + body_start;
		size_t n = have - body_start;
		if (left == 0)
			done = 1;
		for (;;) {
			size_t k = 0;
			while (k < n && !done) {
				if (!chunked) {
					size_t take = n - k;
					if (left >= 0 && (long long)take > left)
						take = (size_t)left;
					if (take && buf_add(out, p + k, take))
						goto out;
					k += take;
					if (left >= 0) {
						left -= (long long)take;
						if (left == 0)
							done = 1;
					}
					if (!take)
						break;
				} else if (cstate == 0) {
					char c = (char)p[k++];
					if (c == '\n') {
						csize[csize_len] = 0;
						cleft = (size_t)strtoul(csize, NULL, 16);
						csize_len = 0;
						if (!cleft)
							done = 1;
						else
							cstate = 1;
					} else if (c != '\r' && csize_len < sizeof csize - 1) {
						csize[csize_len++] = c;
					}
				} else if (cstate == 1) {
					size_t take = n - k < cleft ? n - k : cleft;
					if (buf_add(out, p + k, take))
						goto out;
					k += take;
					cleft -= take;
					if (!cleft)
						cstate = 2;
				} else if (p[k++] == '\n') {
					cstate = 0;
				}
			}
			if (done)
				break;
			rc = mbedtls_ssl_read(&ssl, io, 16384);
			if (rc == MBEDTLS_ERR_SSL_WANT_READ || rc == MBEDTLS_ERR_SSL_WANT_WRITE) {
				n = 0;
				continue;
			}
			if (rc <= 0) {
				if (chunked || left > 0) {
					tls_error = rc;
					goto out;
				}
				break;
			}
			p = io;
			n = (size_t)rc;
		}
	}
	if (!out->data && buf_add(out, "", 0))
		goto out;
	result = 0;
out:
	mbedtls_ssl_free(&ssl);
	mbedtls_net_free(&net);
	buf_free(&request);
	free(headers);
	free(io);
	return result;
}

/* ------------------------------------------------------------------------------------------------ the session */

typedef struct {
	char token[80], id[80], name[TEXT], art[1024];
	int quickmix;
} station_t;

typedef struct {
	int advert;
	char track_token[TOKEN], ad_token[TOKEN];
	char url[URL_SIZE], title[TEXT], artist[TEXT], album[TEXT], art[1024], gain[24];
	int tlen, rating, feedback;
	time_t fetched;
} item_t;

typedef struct {
	time_t when;
	char station[80];
} skip_t;

typedef struct {
	char partner_id[64], partner_token[TOKEN], user_id[80], user_token[TOKEN];
	long offset;                    /* Pandora's clock less this machine's, seconds */
	int partner_ok;
	int has_ads, subscriber, timeout_minutes, skip_hour, skip_day;
	/* what stands in for the password between starts: kind "access" (id = listener id, secret = access token)
	   or "device" (id = device id); empty when nothing is kept */
	char state_path[512], kind[16], kept_id[128], kept_secret[TOKEN];
	char error[240];
	int code;                       /* Pandora's code of the last refusal; 0 none; -1 transport */
	const char *result;             /* the "result" value inside the last reply */
	station_t *stations;
	int station_count;
	item_t queue[MAX_QUEUE];
	int queue_len, queue_at;
	char queue_station[80];
	item_t current, previous;       /* the item handed out last, and the one before (it may still be playing) */
	int current_valid, previous_valid, serial;
	skip_t skips[MAX_SKIPS];
	int skip_count;
} session_t;

static void say(const char *fmt, ...)
{
	va_list ap;
	time_t now = time(NULL);
	struct tm *tm = localtime(&now);
	printf("%02d:%02d:%02d ", tm->tm_hour, tm->tm_min, tm->tm_sec);
	va_start(ap, fmt);
	vprintf(fmt, ap);
	va_end(ap);
	printf("\n");
	fflush(stdout);
}

/* One call of the device interface. level 0: no token, not enciphered (the partner sign-in); 1: the partner's
   token; 2: the listener's token. `args` is the inside of the JSON object, without braces, or "".
   0 with s->result set, or -1 with s->code and s->error. */
static int api(session_t *s, const char *method, const char *args, int level, buf_t *reply)
{
	buf_t body = { 0 }, path = { 0 }, sent = { 0 };
	const char *root, *stat;
	char text[TEXT];
	int status = 0, rc = -1;
	s->code = -1;
	s->result = NULL;
	buf_free(reply);
	if (buf_puts(&body, "{") || (args && *args && (buf_puts(&body, args) || (level && buf_puts(&body, ",")))))
		goto build;
	if (level == 1 && buf_field(&body, "partnerAuthToken", s->partner_token, 1))
		goto build;
	if (level == 2 && buf_field(&body, "userAuthToken", s->user_token, 1))
		goto build;
	if (level && buf_printf(&body, "\"syncTime\":%ld", (long)time(NULL) + s->offset))
		goto build;
	if (buf_puts(&body, "}") || buf_printf(&path, "/services/json/?method=%s", method))
		goto build;
	if (level) {
		if (buf_puts(&path, "&partner_id=") || buf_url(&path, s->partner_id))
			goto build;
		if (level == 2 && (buf_puts(&path, "&user_id=") || buf_url(&path, s->user_id)))
			goto build;
		if (buf_puts(&path, "&auth_token=") || buf_url(&path, level == 2 ? s->user_token : s->partner_token))
			goto build;
		if (bf_hex(&g_enc, body.data, body.len, &sent))
			goto build;
	} else if (buf_add(&sent, body.data, body.len))
		goto build;
	if (https_post(API_HOST, (const char *)path.data, sent.data, sent.len, reply, &status)) {
		snprintf(s->error, sizeof s->error, "Pandora could not be reached (%s, -0x%04x)", method,
			 (unsigned)(tls_error < 0 ? -tls_error : tls_error));
		say("%s: no answer (transport -0x%04x)", method, (unsigned)(tls_error < 0 ? -tls_error : tls_error));
		goto out;
	}
	root = (const char *)reply->data;
	stat = obj_get(root, "stat");
	if (stat && !val_text(stat, text, sizeof text) && !strcmp(text, "ok")) {
		s->result = obj_get(root, "result");
		s->code = 0;
		say("%s: HTTP %d ok", method, status);
		rc = 0;
		goto out;
	}
	s->code = (int)val_long(obj_get(root, "code"), -1);
	if (s->code < 0) {
		snprintf(s->error, sizeof s->error, "Pandora answered HTTP %d without a result (%s)", status, method);
		s->code = -1;
	} else
		snprintf(s->error, sizeof s->error, "Pandora refused %s (code %d)", method, s->code);
	say("%s: HTTP %d refused, code %d", method, status, s->code);
	goto out;
build:
	snprintf(s->error, sizeof s->error, "%s: the request could not be built", method);
out:
	buf_free(&body);
	buf_free(&path);
	buf_free(&sent);
	return rc;
}

static int partner_login(session_t *s)
{
	buf_t reply = { 0 };
	char sync[128];
	unsigned char clear[64];
	int n, rc = -1;
	s->partner_ok = 0;
	if (api(s, "auth.partnerLogin", "\"username\":\"" PD_USER "\",\"password\":\"" PD_PASS "\",\"deviceModel\":\""
		PD_MODEL "\",\"version\":\"" PD_VERSION "\"", 0, &reply))
		goto out;
	if (val_text(obj_get(s->result, "partnerId"), s->partner_id, sizeof s->partner_id) ||
	    val_text(obj_get(s->result, "partnerAuthToken"), s->partner_token, sizeof s->partner_token) ||
	    val_text(obj_get(s->result, "syncTime"), sync, sizeof sync)) {
		snprintf(s->error, sizeof s->error, "the partner sign-in's reply lacks a field");
		goto out;
	}
	/* the service's clock: enciphered, four bytes of filling, then the seconds as digits */
	n = bf_unhex(&g_dec, sync, clear, sizeof clear - 1);
	if (n < 14) {
		snprintf(s->error, sizeof s->error, "the partner sign-in's clock could not be read");
		goto out;
	}
	clear[14] = 0;
	s->offset = atol((const char *)clear + 4) - (long)time(NULL);
	say("partner sign-in: clock offset %ld s", s->offset);
	s->partner_ok = 1;
	rc = 0;
out:
	buf_free(&reply);
	return rc;
}

/* the listener's sign-in; `how` is the inside of the JSON object that says by what (never logged) */
static int user_login(session_t *s, const char *how)
{
	buf_t reply = { 0 }, args = { 0 };
	int rc = -1;
	s->user_token[0] = 0;
	if (buf_puts(&args, how) ||
	    buf_puts(&args, ",\"returnIsSubscriber\":true,\"includeDailySkipLimit\":true,\"includeSkipDelay\":true,"
		     "\"returnCapped\":true")) {
		snprintf(s->error, sizeof s->error, "sign-in: the request could not be built");
		goto out;
	}
	if (api(s, "auth.userLogin", (const char *)args.data, 1, &reply))
		goto out;
	if (val_text(obj_get(s->result, "userId"), s->user_id, sizeof s->user_id) ||
	    val_text(obj_get(s->result, "userAuthToken"), s->user_token, sizeof s->user_token) || !s->user_token[0]) {
		s->user_token[0] = 0;
		snprintf(s->error, sizeof s->error, "the sign-in's reply lacks the listener's token");
		goto out;
	}
	s->has_ads = val_true(obj_get(s->result, "hasAudioAds"));
	s->subscriber = val_true(obj_get(s->result, "isSubscriber"));
	s->timeout_minutes = (int)val_long(obj_get(s->result, "listeningTimeoutMinutes"), 240);
	s->skip_hour = (int)val_long(obj_get(s->result, "stationHourlySkipLimit"), 6);
	s->skip_day = (int)val_long(obj_get(s->result, "dailySkipLimit"), 48);
	say("listener signed in: adverts %s, subscriber %s, skips %d an hour and %d a day, timeout %d min",
	    s->has_ads ? "yes" : "no", s->subscriber ? "yes" : "no", s->skip_hour, s->skip_day, s->timeout_minutes);
	rc = 0;
out:
	buf_free(&args);
	buf_free(&reply);
	return rc;
}

static int state_load(session_t *s)
{
	FILE *f;
	char *line[3];
	int i, ok = 1;
	line[0] = s->kind;
	line[1] = s->kept_id;
	line[2] = s->kept_secret;
	s->kind[0] = s->kept_id[0] = s->kept_secret[0] = 0;
	if (!s->state_path[0] || !(f = fopen(s->state_path, "r")))
		return -1;
	for (i = 0; i < 3 && ok; i++) {
		size_t size = i == 0 ? sizeof s->kind : i == 1 ? sizeof s->kept_id : sizeof s->kept_secret, n;
		if (!fgets(line[i], (int)size, f)) {
			if (i < 2)
				ok = 0;
			break;
		}
		n = strlen(line[i]);
		while (n && (line[i][n - 1] == '\n' || line[i][n - 1] == '\r'))
			line[i][--n] = 0;
	}
	fclose(f);
	if (!ok || !s->kind[0] || !s->kept_id[0]) {
		s->kind[0] = 0;
		return -1;
	}
	return 0;
}

static void state_save(session_t *s)
{
	FILE *f;
	char temp[540];
	if (!s->state_path[0] || !s->kind[0])
		return;
	snprintf(temp, sizeof temp, "%s.new", s->state_path);
	if (!(f = fopen(temp, "w"))) {
		say("kept sign-in: the file could not be written");
		return;
	}
#ifndef _WIN32
	chmod(temp, 0600);
#endif
	fprintf(f, "%s\n%s\n%s\n", s->kind, s->kept_id, s->kept_secret);
	fclose(f);
	remove(s->state_path);
	if (rename(temp, s->state_path))
		say("kept sign-in: the file could not be put in place");
	else
		say("kept sign-in: saved (%s)", s->kind);
}

static void forget(session_t *s)
{
	if (s->state_path[0])
		remove(s->state_path);
	memset(s->user_token, 0, sizeof s->user_token);
	memset(s->kept_secret, 0, sizeof s->kept_secret);
	s->kind[0] = s->kept_id[0] = s->user_id[0] = 0;
	s->queue_len = s->queue_at = s->current_valid = s->previous_valid = s->station_count = 0;
	s->queue_station[0] = 0;
}

/* signed in again from what is kept. -1 with code 0: nothing is kept (the applet asks for a sign-in) */
static int resume(session_t *s)
{
	buf_t how = { 0 };
	int rc = -1;
	if (!s->kind[0]) {
		s->code = 0;
		snprintf(s->error, sizeof s->error, "signin");
		return -1;
	}
	if (!s->partner_ok && partner_login(s))
		return -1;
	if (!strcmp(s->kind, "access")) {
		if (buf_puts(&how, "\"loginType\":\"accessToken\",") || buf_field(&how, "accessToken", s->kept_secret, 1) ||
		    buf_field(&how, "listenerId", s->kept_id, 0))
			goto out;
	} else if (buf_puts(&how, "\"loginType\":\"deviceId\",") || buf_field(&how, "deviceId", s->kept_id, 0))
		goto out;
	rc = user_login(s, (const char *)how.data);
	if (rc && (s->code == 1002 || s->code == 1009)) {
		/* the service no longer takes what was kept: the listener must sign in again */
		say("kept sign-in: refused (code %d); forgotten", s->code);
		forget(s);
		s->code = 0;
		snprintf(s->error, sizeof s->error, "signin");
	}
out:
	buf_free(&how);
	return rc;
}

/* a call as the listener: signed in first when needed, and once more when the token or the clock is refused */
static int user_call(session_t *s, const char *method, const char *args, buf_t *reply)
{
	int attempt;
	for (attempt = 0; attempt < 2; attempt++) {
		if (!s->partner_ok && partner_login(s))
			return -1;
		if (!s->user_token[0] && resume(s))
			return -1;
		if (!api(s, method, args, 2, reply))
			return 0;
		if (s->code == 1001 || s->code == 13) {         /* a token run out, or the clocks apart */
			s->partner_ok = 0;
			s->user_token[0] = 0;
			continue;
		}
		return -1;
	}
	return -1;
}

static int random_hex(char *out, size_t bytes)
{
	unsigned char value[32];
	size_t i;
	if (bytes > sizeof value || mbedtls_ctr_drbg_random(&drbg, value, bytes))
		return -1;
	for (i = 0; i < bytes; i++)
		sprintf(out + i * 2, "%02x", value[i]);
	return 0;
}

/* After a sign-in with name and password: get from the service something to sign in with next time, so that the
   password need not be kept. Measured: a random device
   id linked to the account (user.associateDevice) is taken by a later sign-in of login type "deviceId"; the
   access token its own app keeps is refused to this partner identity (auth.generateAccessToken, codes 8 and 9),
   and is asked for only should the link be refused. The service gave no way to remove a link (unlinking was
   refused, code 9): signing out here forgets the id, which nobody else has. */
static void keep_signin(session_t *s)
{
	buf_t reply = { 0 }, args = { 0 };
	char device[65];
	s->kind[0] = 0;
	if (!random_hex(device, 16) && !buf_field(&args, "deviceId", device, 0) &&
	    !api(s, "user.associateDevice", (const char *)args.data, 2, &reply)) {
		strcpy(s->kind, "device");
		copy_text(s->kept_id, sizeof s->kept_id, device, strlen(device));
		s->kept_secret[0] = 0;
	} else {
		buf_free(&args);
		if (!buf_field(&args, "listenerId", s->user_id, 0) &&
		    !api(s, "auth.generateAccessToken", (const char *)args.data, 2, &reply) &&
		    !val_text(obj_get(s->result, "accessToken"), s->kept_secret, sizeof s->kept_secret) && s->kept_secret[0]) {
			strcpy(s->kind, "access");
			copy_text(s->kept_id, sizeof s->kept_id, s->user_id, strlen(s->user_id));
		}
	}
	buf_free(&args);
	buf_free(&reply);
	if (s->kind[0])
		state_save(s);
	else
		say("kept sign-in: the service gave nothing to keep; signed in until this helper stops");
}

static int signin(session_t *s, const char *user, const char *pass)
{
	buf_t how = { 0 };
	int rc = -1;
	if (partner_login(s))
		return -1;
	if (buf_puts(&how, "\"loginType\":\"user\",") || buf_field(&how, "username", user, 1) ||
	    buf_field(&how, "password", pass, 0)) {
		snprintf(s->error, sizeof s->error, "sign-in: the request could not be built");
		goto out;
	}
	s->queue_len = s->queue_at = s->current_valid = s->previous_valid = s->station_count = 0;
	rc = user_login(s, (const char *)how.data);
	if (rc) {
		if (s->code == 1002)
			snprintf(s->error, sizeof s->error, "wrong");       /* the name or the password is not right */
		goto out;
	}
	keep_signin(s);
	s->code = 0;
out:
	buf_free(&how);
	return rc;
}

/* ------------------------------------------------------------------------------------------------ stations */

static int load_stations(session_t *s)
{
	buf_t reply = { 0 };
	const char *e;
	int n = 0;
	if (user_call(s, "user.getStationList", "\"includeStationArtUrl\":true", &reply)) {
		buf_free(&reply);
		return -1;
	}
	if (!s->stations && !(s->stations = calloc(MAX_STATIONS, sizeof *s->stations))) {
		buf_free(&reply);
		return -1;
	}
	for (e = arr_first(obj_get(s->result, "stations")); e && n < MAX_STATIONS; e = arr_next(e)) {
		station_t *st = &s->stations[n];
		memset(st, 0, sizeof *st);
		if (val_text(obj_get(e, "stationToken"), st->token, sizeof st->token) || !st->token[0])
			continue;
		if (val_text(obj_get(e, "stationId"), st->id, sizeof st->id))
			copy_text(st->id, sizeof st->id, st->token, strlen(st->token));
		val_text(obj_get(e, "stationName"), st->name, sizeof st->name);
		val_text(obj_get(e, "artUrl"), st->art, sizeof st->art);
		st->quickmix = val_true(obj_get(e, "isQuickMix"));
		n++;
	}
	s->station_count = n;
	say("stations: %d", n);
	buf_free(&reply);
	return 0;
}

static const station_t *find_station(session_t *s, const char *token)
{
	int i;
	for (i = 0; i < s->station_count; i++)
		if (!strcmp(s->stations[i].token, token))
			return &s->stations[i];
	return NULL;
}

/* ------------------------------------------------------------------------------------------------ track lists */

static int load_playlist(session_t *s, const char *station)
{
	buf_t reply = { 0 }, args = { 0 };
	const char *e;
	int songs = 0, adverts = 0, rc = -1;
	s->queue_len = s->queue_at = 0;
	copy_text(s->queue_station, sizeof s->queue_station, station, strlen(station));
	if (buf_field(&args, "stationToken", station, 1) ||
	    buf_puts(&args, "\"additionalAudioUrl\":\"HTTP_128_MP3\",\"includeTrackLength\":true,"
		     "\"audioAdPodCapable\":true")) {
		snprintf(s->error, sizeof s->error, "track list: the request could not be built");
		goto out;
	}
	if (user_call(s, "station.getPlaylist", (const char *)args.data, &reply))
		goto out;
	for (e = arr_first(obj_get(s->result, "items")); e && s->queue_len < MAX_QUEUE; e = arr_next(e)) {
		item_t *it = &s->queue[s->queue_len];
		const char *extra;
		memset(it, 0, sizeof *it);
		it->fetched = time(NULL);
		if (!val_text(obj_get(e, "adToken"), it->ad_token, sizeof it->ad_token) && it->ad_token[0]) {
			it->advert = 1;
			adverts++;
			s->queue_len++;
			continue;
		}
		if (val_text(obj_get(e, "trackToken"), it->track_token, sizeof it->track_token) || !it->track_token[0])
			continue;
		/* the address asked for as MP3: one text, or a list of them when several forms are asked for */
		extra = obj_get(e, "additionalAudioUrl");
		if (extra && *ws(extra) == '[')
			extra = arr_first(extra);
		if (val_text(extra, it->url, sizeof it->url) || strncmp(it->url, "http", 4)) {
			say("a song without an MP3 address: left out");
			continue;
		}
		val_text(obj_get(e, "songName"), it->title, sizeof it->title);
		val_text(obj_get(e, "artistName"), it->artist, sizeof it->artist);
		val_text(obj_get(e, "albumName"), it->album, sizeof it->album);
		val_text(obj_get(e, "albumArtUrl"), it->art, sizeof it->art);
		val_text(obj_get(e, "trackGain"), it->gain, sizeof it->gain);
		it->tlen = (int)val_long(obj_get(e, "trackLength"), 0);
		it->rating = (int)val_long(obj_get(e, "songRating"), 0);
		it->feedback = val_true(obj_get(e, "allowFeedback"));
		songs++;
		s->queue_len++;
	}
	say("track list: %d songs, %d adverts", songs, adverts);
	if (!s->queue_len) {
		snprintf(s->error, sizeof s->error, "Pandora gave an empty track list");
		s->code = -1;
		goto out;
	}
	rc = 0;
out:
	buf_free(&args);
	buf_free(&reply);
	return rc;
}

/* An advert item is a token only; its sound, name and the tokens to report it with come from a second call. The
   advert is reported (ad.registerAd) as it is handed to the player, as Pandora's own clients do just before
   play. 0: `it` is filled and playable; 1: this advert has no sound this radio plays (left out, not reported). */
static int load_advert(session_t *s, item_t *it)
{
	buf_t reply = { 0 }, args = { 0 }, report = { 0 };
	const char *map, *tokens, *end;
	static const char *const quality[] = { "highQuality", "mediumQuality", "lowQuality" };
	char encoding[32], seen[120];
	const station_t *st = find_station(s, s->queue_station);
	size_t i;
	int rc = 1, playable;
	seen[0] = 0;
	if (buf_field(&args, "adToken", it->ad_token, 1) ||
	    buf_puts(&args, "\"returnAdTrackingTokens\":true,\"supportAudioAds\":true,\"includeBannerAd\":false") ||
	    user_call(s, "ad.getAdMetadata", (const char *)args.data, &reply))
		goto out;
	map = obj_get(s->result, "audioUrlMap");
	it->url[0] = 0;
	for (i = 0; map && i < sizeof quality / sizeof quality[0]; i++) {
		const char *entry = obj_get(map, quality[i]);
		if (!entry)
			continue;
		val_text(obj_get(entry, "encoding"), encoding, sizeof encoding);
		if (strlen(seen) + strlen(encoding) + 2 < sizeof seen) {
			strcat(seen, encoding);
			strcat(seen, " ");
		}
		/* never played: were an MP3 form given one day, "--play-adverts" would hand it to the player */
		if (g_play_adverts && !it->url[0] && strstr(encoding, "mp3"))
			val_text(obj_get(entry, "audioUrl"), it->url, sizeof it->url);
	}
	playable = !strncmp(it->url, "http", 4);
	val_text(obj_get(s->result, "title"), it->title, sizeof it->title);
	val_text(obj_get(s->result, "companyName"), it->artist, sizeof it->artist);
	val_text(obj_get(s->result, "imageUrl"), it->art, sizeof it->art);
	it->album[0] = 0;
	it->tlen = 0;
	it->feedback = 0;
	tokens = obj_get(s->result, "adTrackingTokens");
	/* An item with no tracking tokens has nothing to report: the second
	   advert of a list can come without sound forms, and its report is then refused with code 9. */
	if (tokens && *ws(tokens) == '[' && !arr_first(tokens))
		say("advert: no tracking tokens; nothing to report");
	else if (tokens && *ws(tokens) == '[' && st) {
		end = skip_value(tokens);
		if (!buf_field(&report, "stationId", st->id, 1) && !buf_puts(&report, "\"adTrackingTokens\":") &&
		    !buf_add(&report, tokens, (size_t)(end - tokens))) {
			buf_t answer = { 0 };
			if (user_call(s, "ad.registerAd", (const char *)report.data, &answer))
				say("advert: the report was refused (code %d)", s->code);
			else
				say("advert: reported");
			buf_free(&answer);
		}
	} else
		say("advert: no tokens to report it with");
	if (!playable)
		say("advert: dropped, not played (forms given: %s)", seen[0] ? seen : "none");
	rc = playable ? 0 : 1;
out:
	buf_free(&args);
	buf_free(&reply);
	buf_free(&report);
	return rc;
}

/* skips used on this station in the last hour, and on all stations in the last day */
static void skips_used(session_t *s, const char *station, int *hour, int *day)
{
	time_t now = time(NULL);
	int i, kept = 0;
	*hour = *day = 0;
	for (i = 0; i < s->skip_count; i++) {
		if (now - s->skips[i].when >= 86400)
			continue;
		s->skips[kept++] = s->skips[i];
		(*day)++;
		if (now - s->skips[i].when < 3600 && !strcmp(s->skips[i].station, station))
			(*hour)++;
	}
	s->skip_count = kept;
}

static int skips_left(session_t *s, const char *station)
{
	int hour, day, left;
	skips_used(s, station, &hour, &day);
	left = s->skip_hour - hour;
	if (s->skip_day - day < left)
		left = s->skip_day - day;
	return left < 0 ? 0 : left;
}

/* The next item of a station. `skip`: the listener skipped the item handed out last. Errors the applet knows by
   word: "signin" (no listener), "skiplimit", "adskip" (an advert is not skipped). */
/* the item of that tid among the two kept (the one handed out last and the one before), or NULL */
static item_t *item_of(session_t *s, int tid)
{
	if (s->current_valid && tid == s->serial)
		return &s->current;
	if (s->previous_valid && tid == s->serial - 1)
		return &s->previous;
	return NULL;
}

static int next_item(session_t *s, const char *station, int skip, int last)
{
	int tries;
	if (strcmp(station, s->queue_station)) {
		s->queue_len = s->queue_at = 0;
		s->current_valid = s->previous_valid = 0;
	}
	if (skip && !strcmp(station, s->queue_station)) {
		const item_t *skipped = item_of(s, last);
		if (skipped && skipped->advert) {
			s->code = 0;
			snprintf(s->error, sizeof s->error, "adskip");
			return -1;
		}
		if (skips_left(s, station) <= 0) {
			s->code = 0;
			snprintf(s->error, sizeof s->error, "skiplimit");
			return -1;
		}
		if (s->skip_count == MAX_SKIPS) {
			memmove(s->skips, s->skips + 1, sizeof s->skips[0] * (MAX_SKIPS - 1));
			s->skip_count--;
		}
		s->skips[s->skip_count].when = time(NULL);
		copy_text(s->skips[s->skip_count].station, sizeof s->skips[0].station, station, strlen(station));
		s->skip_count++;
		say("a skip counted: %d left on this station", skips_left(s, station));
	}
	if (!s->station_count)
		load_stations(s);                               /* for an advert's report; a failure shows below */
	for (tries = 0; tries < 2 * MAX_QUEUE; tries++) {
		item_t *it;
		if (s->queue_at < s->queue_len && time(NULL) - s->queue[s->queue_at].fetched > g_queue_age) {
			say("track list: older than %d s, asked for again", g_queue_age);
			s->queue_len = s->queue_at = 0;
		}
		if (s->queue_at >= s->queue_len && load_playlist(s, station))
			return -1;
		it = &s->queue[s->queue_at++];
		if (it->advert && !g_adverts) {
			say("an advert item: passed over");
			continue;
		}
		if (it->advert) {
			int rc = load_advert(s, it);
			if (rc < 0)
				return -1;
			if (rc)
				continue;
		}
		s->previous = s->current;
		s->previous_valid = s->current_valid;
		s->current = *it;
		s->current_valid = 1;
		s->serial++;
		return 0;
	}
	snprintf(s->error, sizeof s->error, "no playable item in Pandora's track lists");
	s->code = -1;
	return -1;
}

static int rate(session_t *s, int tid, int positive)
{
	buf_t reply = { 0 }, args = { 0 };
	item_t *it = item_of(s, tid);
	int rc = -1;
	if (!it || it->advert) {
		s->code = 0;
		snprintf(s->error, sizeof s->error, "nothing to rate");
		return -1;
	}
	if (!buf_field(&args, "stationToken", s->queue_station, 1) &&
	    !buf_field(&args, "trackToken", it->track_token, 1) &&
	    !buf_printf(&args, "\"isPositive\":%s", positive ? "true" : "false"))
		rc = user_call(s, "station.addFeedback", (const char *)args.data, &reply);
	if (!rc)
		it->rating = positive ? 1 : 0;
	buf_free(&args);
	buf_free(&reply);
	return rc;
}

static int tired(session_t *s, int tid)
{
	buf_t reply = { 0 }, args = { 0 };
	const item_t *it = item_of(s, tid);
	int rc = -1;
	if (!it || it->advert) {
		s->code = 0;
		snprintf(s->error, sizeof s->error, "nothing to set aside");
		return -1;
	}
	if (!buf_field(&args, "trackToken", it->track_token, 0))
		rc = user_call(s, "user.sleepSong", (const char *)args.data, &reply);
	buf_free(&args);
	buf_free(&reply);
	return rc;
}

/* ------------------------------------------------------------------------------------------------ search */

#define MAX_FOUND 40
typedef struct {
	char kind[8], name[TEXT], artist[TEXT], token[160];
	long score;
} found_t;

/* Pandora's search (music.search, as the reference clients ask it): artists, songs and genre stations, each with
   a token a station can be made from. The best matches first, by Pandora's own score; at most MAX_FOUND. */
static int search(session_t *s, const char *text, buf_t *out)
{
	static const struct {
		const char *list, *kind, *name;
	} part[] = { { "artists", "artist", "artistName" }, { "songs", "song", "songName" },
		     { "genreStations", "genre", "stationName" } };
	buf_t reply = { 0 }, args = { 0 };
	found_t *found = calloc(MAX_FOUND, sizeof *found);
	const char *e;
	size_t p;
	int n = 0, i, rc = -1;
	if (!found)
		return -1;
	if (buf_field(&args, "searchText", text, 1) ||
	    buf_puts(&args, "\"includeNearMatches\":true,\"includeGenreStations\":true") ||
	    user_call(s, "music.search", (const char *)args.data, &reply))
		goto out;
	for (p = 0; p < sizeof part / sizeof part[0]; p++)
		for (e = arr_first(obj_get(s->result, part[p].list)); e; e = arr_next(e)) {
			found_t item, *slot;
			memset(&item, 0, sizeof item);
			if (val_text(obj_get(e, "musicToken"), item.token, sizeof item.token) || !item.token[0] ||
			    val_text(obj_get(e, part[p].name), item.name, sizeof item.name) || !item.name[0])
				continue;
			strcpy(item.kind, part[p].kind);
			if (p == 1)
				val_text(obj_get(e, "artistName"), item.artist, sizeof item.artist);
			item.score = val_long(obj_get(e, "score"), 0);
			/* kept in order of score; when full, a better one pushes the last out */
			for (i = n; i > 0 && found[i - 1].score < item.score; i--)
				;
			if (i >= MAX_FOUND)
				continue;
			if (n < MAX_FOUND)
				n++;
			slot = &found[i];
			memmove(slot + 1, slot, sizeof *slot * (size_t)(n - 1 - i));
			*slot = item;
		}
	say("search: %d results", n);
	buf_puts(out, "{\"results\":[");
	for (i = 0; i < n; i++) {
		buf_puts(out, i ? ",{" : "{");
		buf_field(out, "kind", found[i].kind, 1);
		buf_field(out, "name", found[i].name, 1);
		buf_field(out, "artist", found[i].artist, 1);
		buf_field(out, "token", found[i].token, 0);
		buf_puts(out, "}");
	}
	rc = buf_puts(out, "]}");
out:
	free(found);
	buf_free(&args);
	buf_free(&reply);
	return rc;
}

/* Pandora's genre stations (station.getGenreStations): categories, each a list of ready-made stations. The reply
   is kept for a day, so that opening a category costs no call. `index` -1: the categories with their counts;
   else the stations of that category, each with the token a station of the listener's is made from (the
   station's own token, as pianobar uses it). */
static buf_t g_genres;
static const char *g_genre_result;
static time_t g_genres_at;

static int genres(session_t *s, int index, buf_t *out)
{
	const char *c, *e;
	char name[TEXT], token[160];
	int n = 0, any = 0;
	if (!g_genre_result || time(NULL) - g_genres_at > 86400) {
		g_genre_result = NULL;
		if (user_call(s, "station.getGenreStations", "", &g_genres))
			return -1;
		g_genre_result = s->result;
		g_genres_at = time(NULL);
	}
	buf_puts(out, index < 0 ? "{\"categories\":[" : "{\"stations\":[");
	for (c = arr_first(obj_get(g_genre_result, "categories")); c; c = arr_next(c), n++) {
		if (index < 0) {
			int count = 0;
			for (e = arr_first(obj_get(c, "stations")); e; e = arr_next(e))
				count++;
			if (val_text(obj_get(c, "categoryName"), name, sizeof name) || !name[0] || !count)
				continue;
			buf_puts(out, any++ ? ",{" : "{");
			buf_field(out, "name", name, 1);
			buf_printf(out, "\"index\":%d,\"count\":%d}", n, count);
		} else if (n == index) {
			for (e = arr_first(obj_get(c, "stations")); e; e = arr_next(e)) {
				if (val_text(obj_get(e, "stationToken"), token, sizeof token) || !token[0] ||
				    val_text(obj_get(e, "stationName"), name, sizeof name) || !name[0])
					continue;
				buf_puts(out, any++ ? ",{" : "{");
				buf_field(out, "name", name, 1);
				buf_field(out, "token", token, 0);
				buf_puts(out, "}");
			}
			break;
		}
	}
	say("genres: %d %s", any, index < 0 ? "categories" : "stations");
	return buf_puts(out, "]}");
}

/* a station made in the listener's account from a search result's token (station.createStation); Pandora
   answers with the station, which is an existing one when the account already has it */
static int create_station(session_t *s, const char *music_token, buf_t *out)
{
	buf_t reply = { 0 }, args = { 0 };
	char token[80], name[TEXT];
	int rc = -1;
	if (buf_field(&args, "musicToken", music_token, 0) ||
	    user_call(s, "station.createStation", (const char *)args.data, &reply))
		goto out;
	if (val_text(obj_get(s->result, "stationToken"), token, sizeof token) || !token[0]) {
		snprintf(s->error, sizeof s->error, "the new station's reply lacks its token");
		s->code = -1;
		goto out;
	}
	val_text(obj_get(s->result, "stationName"), name, sizeof name);
	s->station_count = 0;                           /* the list is read again when next needed */
	say("station made or found");
	rc = (buf_puts(out, "{") || buf_field(out, "token", token, 1) || buf_field(out, "name", name, 0) ||
	      buf_puts(out, "}")) ? -1 : 0;
out:
	buf_free(&args);
	buf_free(&reply);
	return rc;
}

/* Station Mode: the modes a station offers, and one of them set. Pandora's app's
   own calls, served to this sign-in; the track lists asked
   for afterward follow the mode. `set` < 0 only lists. A set is read back: for some minutes after a change
   Pandora's reads can disagree with one another, so a read that does not show the mode is
   answered by one more set and one more read, and "settled" says whether the last read showed it. Modes for
   paying listeners only are left out for a listener who is not one. */
static int modes(session_t *s, const char *station, long set, buf_t *out)
{
	buf_t reply = { 0 }, args = { 0 };
	const station_t *st;
	const char *e;
	char name[TEXT], about[TEXT];
	long current = -1;
	int rc = -1, any = 0, settled = 1, round;
	if (!s->station_count)
		load_stations(s);
	st = find_station(s, station);
	if (set >= 0) {
		for (round = 0; round < 2; round++) {
			buf_free(&args);
			if (buf_field(&args, "stationId", st ? st->id : station, 1) ||
			    buf_printf(&args, "\"modeId\":%ld", set) ||
			    user_call(s, "interactiveradio.v1.setAndGetAvailableModes", (const char *)args.data, &reply))
				goto out;
			mbedtls_net_usleep(2000000);
			buf_free(&args);
			if (buf_field(&args, "stationId", st ? st->id : station, 0) ||
			    user_call(s, "interactiveradio.v1.getAvailableModesSimple", (const char *)args.data, &reply))
				goto out;
			settled = val_long(obj_get(s->result, "currentModeId"), -1) == set;
			if (settled)
				break;
			say("station mode: a read did not show the mode set; set once more");
		}
		/* the songs in hand were chosen under the old mode: the next item comes from a new track list */
		if (!strcmp(station, s->queue_station))
			s->queue_len = s->queue_at = 0;
		say("station mode: set, %s", settled ? "read back" : "not yet read back");
	} else {
		if (buf_field(&args, "stationId", st ? st->id : station, 0) ||
		    user_call(s, "interactiveradio.v1.getAvailableModesSimple", (const char *)args.data, &reply))
			goto out;
	}
	current = set >= 0 ? set : val_long(obj_get(s->result, "currentModeId"), 0);
	buf_printf(out, "{\"current\":%ld,\"settled\":%s,\"modes\":[", current, settled ? "true" : "false");
	for (e = arr_first(obj_get(s->result, "availableModes")); e; e = arr_next(e)) {
		long id = val_long(obj_get(e, "modeId"), -1);
		const char *available = obj_get(e, "isModeAvailable");
		if (id < 0 || (available && !val_true(available)) ||
		    (val_true(obj_get(e, "isPremiumOnly")) && !s->subscriber) ||
		    val_text(obj_get(e, "modeName"), name, sizeof name) || !name[0])
			continue;
		val_text(obj_get(e, "modeDescription"), about, sizeof about);
		buf_puts(out, any++ ? ",{" : "{");
		buf_field(out, "name", name, 1);
		buf_field(out, "about", about, 1);
		buf_printf(out, "\"id\":%ld}", id);
	}
	say("station modes: %d offered", any);
	rc = buf_puts(out, "]}");
out:
	buf_free(&args);
	buf_free(&reply);
	return rc;
}

/* a station removed from the listener's account (station.deleteStation); never Shuffle, which is not a station
   of the listener's making */
static int delete_station(session_t *s, const char *station)
{
	buf_t reply = { 0 }, args = { 0 };
	const station_t *st;
	int rc = -1;
	if (!s->station_count)
		load_stations(s);
	st = find_station(s, station);
	if (st && st->quickmix) {
		s->code = 0;
		snprintf(s->error, sizeof s->error, "Shuffle cannot be deleted");
		return -1;
	}
	if (!buf_field(&args, "stationToken", station, 0))
		rc = user_call(s, "station.deleteStation", (const char *)args.data, &reply);
	if (!rc) {
		s->station_count = 0;                   /* the list is read again when next needed */
		if (!strcmp(station, s->queue_station)) {
			s->queue_len = s->queue_at = 0;
			s->queue_station[0] = 0;
		}
		say("station deleted");
	}
	buf_free(&args);
	buf_free(&reply);
	return rc;
}

/* ------------------------------------------------------------------------------------------------ the loopback server */

static int send_all(mbedtls_net_context *client, const unsigned char *data, size_t len)
{
	size_t done = 0;
	while (done < len) {
		int rc = mbedtls_net_send(client, data + done, len - done);
		if (rc <= 0)
			return -1;
		done += (size_t)rc;
	}
	return 0;
}

static void send_json(mbedtls_net_context *client, int status, const char *body)
{
	char headers[256];
	int n = snprintf(headers, sizeof headers, "HTTP/1.0 %d %s\r\nContent-Type: application/json\r\n"
			 "Content-Length: %u\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n",
			 status, status == 200 ? "OK" : status == 400 ? "Bad Request" : status == 404 ? "Not Found" : "Bad Gateway",
			 (unsigned)strlen(body));
	if (n > 0 && send_all(client, (const unsigned char *)headers, (size_t)n) == 0)
		send_all(client, (const unsigned char *)body, strlen(body));
}

/* a refusal: the reason as the applet reads it, and Pandora's code when it gave one */
static void send_error(mbedtls_net_context *client, session_t *s)
{
	buf_t body = { 0 };
	if (!buf_puts(&body, "{") && !buf_field(&body, "error", s->error, 1) && !buf_printf(&body, "\"code\":%d}", s->code))
		send_json(client, 200, (const char *)body.data);
	buf_free(&body);
}

static int query_value(const char *target, const char *name, char *out, size_t size)
{
	const char *query = strchr(target, '?'), *p;
	size_t name_len = strlen(name);
	if (!query)
		return -1;
	p = query + 1;
	while (*p) {
		const char *end = strchr(p, '&');
		if (!end)
			end = p + strlen(p);
		if (!strncmp(p, name, name_len) && p[name_len] == '=') {
			char encoded[1024];
			copy_text(encoded, sizeof encoded, p + name_len + 1, (size_t)(end - p - name_len - 1));
			return url_decode(encoded, out, size);
		}
		p = *end ? end + 1 : end;
	}
	return -1;
}

/* The name and password for a sign-in are left by the applet in a file in memory, two lines, and taken from
   there, so that neither is part of a request line, which the radio's interface may log. Removed as read. */
static char g_signin_file[512] = "/tmp/pdrelay.signin";

static int read_signin_file(char *user, size_t usize, char *pass, size_t psize)
{
	FILE *f = fopen(g_signin_file, "r");
	int ok;
	size_t n;
	if (!f)
		return -1;
	ok = fgets(user, (int)usize, f) && fgets(pass, (int)psize, f);
	fclose(f);
	remove(g_signin_file);
	if (!ok)
		return -1;
	for (n = strlen(user); n && (user[n - 1] == '\n' || user[n - 1] == '\r'); )
		user[--n] = 0;
	for (n = strlen(pass); n && (pass[n - 1] == '\n' || pass[n - 1] == '\r'); )
		pass[--n] = 0;
	return (user[0] && pass[0]) ? 0 : -1;
}

static void send_account(mbedtls_net_context *client, session_t *s)
{
	char body[256];
	snprintf(body, sizeof body, "{\"signedIn\":%s,\"kept\":\"%s\",\"ads\":%s,\"subscriber\":%s,\"timeout\":%d,"
		 "\"skipHour\":%d,\"skipDay\":%d}",
		 (s->kind[0] || s->user_token[0]) ? "true" : "false", s->kind[0] ? s->kind : "memory",
		 s->has_ads ? "true" : "false", s->subscriber ? "true" : "false", s->timeout_minutes, s->skip_hour,
		 s->skip_day);
	send_json(client, 200, body);
}

static void serve_client(mbedtls_net_context *client, session_t *s)
{
	char request[4096], target[2048], station[80], text[32];
	size_t have = 0;
	int rc;
	memset(request, 0, sizeof request);
	while (have + 1 < sizeof request && !strstr(request, "\r\n\r\n")) {
		rc = mbedtls_net_recv(client, (unsigned char *)request + have, sizeof request - have - 1);
		if (rc <= 0)
			return;
		have += (size_t)rc;
		request[have] = 0;
	}
	if (strncmp(request, "GET ", 4)) {
		send_json(client, 400, "{\"error\":\"expected GET\"}");
		return;
	}
	{
		char *start = request + 4, *end = strchr(start, ' ');
		if (!end || end - start >= (int)sizeof target) {
			send_json(client, 400, "{\"error\":\"invalid request target\"}");
			return;
		}
		copy_text(target, sizeof target, start, (size_t)(end - start));
	}
	if (!strcmp(target, "/account")) {
		send_account(client, s);
	} else if (!strcmp(target, "/signin")) {
		static char user[512], pass[512];
		int bad = read_signin_file(user, sizeof user, pass, sizeof pass);
		if (!bad)
			bad = signin(s, user, pass) ? 2 : 0;
		memset(user, 0, sizeof user);
		memset(pass, 0, sizeof pass);
		if (bad == 2)
			send_error(client, s);
		else if (bad)
			send_json(client, 400, "{\"error\":\"nothing to sign in with\"}");
		else
			send_account(client, s);
	} else if (!strcmp(target, "/signout")) {
		forget(s);
		say("signed out");
		send_account(client, s);
	} else if (!strcmp(target, "/stations")) {
		buf_t body = { 0 };
		int pass, i, any = 0;
		if (load_stations(s)) {
			send_error(client, s);
			return;
		}
		buf_puts(&body, "{\"stations\":[");
		for (pass = 0; pass < 2; pass++)                /* Shuffle first, then the rest in Pandora's order */
			for (i = 0; i < s->station_count; i++) {
				const station_t *st = &s->stations[i];
				if (st->quickmix != !pass)
					continue;
				buf_puts(&body, any++ ? ",{" : "{");
				buf_field(&body, "token", st->token, 1);
				buf_field(&body, "name", st->name, 1);
				buf_field(&body, "art", st->art, 1);
				buf_printf(&body, "\"shuffle\":%s}", st->quickmix ? "true" : "false");
			}
		if (!buf_puts(&body, "]}"))
			send_json(client, 200, (const char *)body.data);
		buf_free(&body);
	} else if (!strncmp(target, "/next?", 6)) {
		buf_t body = { 0 };
		const item_t *it = &s->current;
		if (query_value(target, "station", station, sizeof station) || !station[0]) {
			send_json(client, 400, "{\"error\":\"no station\"}");
			return;
		}
		char last[32];
		if (query_value(target, "end", text, sizeof text))
			text[0] = 0;
		if (query_value(target, "last", last, sizeof last))
			last[0] = 0;
		if (next_item(s, station, !strcmp(text, "Skip"), atoi(last))) {
			send_error(client, s);
			return;
		}
		buf_puts(&body, "{");
		buf_field(&body, "url", it->url, 1);
		buf_field(&body, "title", it->title, 1);
		buf_field(&body, "artist", it->artist, 1);
		buf_field(&body, "album", it->album, 1);
		buf_field(&body, "art", it->art, 1);
		buf_field(&body, "gain", it->gain, 1);
		if (!buf_printf(&body, "\"tlen\":%d,\"tid\":\"%d\",\"advert\":%s,\"rating\":%d,\"feedback\":%s,"
				"\"skips\":%d,\"codec\":\"mp3\",\"hls\":false}",
				it->tlen, s->serial, it->advert ? "true" : "false", it->rating,
				it->feedback ? "true" : "false", skips_left(s, station)))
			send_json(client, 200, (const char *)body.data);
		buf_free(&body);
	} else if (!strncmp(target, "/rate?", 6)) {
		char tid[32];
		if (query_value(target, "positive", text, sizeof text) || query_value(target, "tid", tid, sizeof tid)) {
			send_json(client, 400, "{\"error\":\"no rating\"}");
			return;
		}
		if (rate(s, atoi(tid), text[0] == '1'))
			send_error(client, s);
		else
			send_json(client, 200, "{\"ok\":true}");
	} else if (!strncmp(target, "/search?", 8) || !strncmp(target, "/create?", 8)) {
		buf_t body = { 0 };
		char value[512];
		int is_search = target[1] == 's';
		if (query_value(target, is_search ? "q" : "token", value, sizeof value) || !value[0]) {
			send_json(client, 400, "{\"error\":\"nothing asked\"}");
			return;
		}
		if (is_search ? search(s, value, &body) : create_station(s, value, &body))
			send_error(client, s);
		else
			send_json(client, 200, (const char *)body.data);
		buf_free(&body);
	} else if (!strcmp(target, "/genres") || !strncmp(target, "/genre?", 7)) {
		buf_t body = { 0 };
		int index = -1;
		if (target[6] == '?') {
			if (query_value(target, "i", text, sizeof text) || !isdigit((unsigned char)text[0])) {
				send_json(client, 400, "{\"error\":\"no category\"}");
				return;
			}
			index = atoi(text);
		}
		if (genres(s, index, &body))
			send_error(client, s);
		else
			send_json(client, 200, (const char *)body.data);
		buf_free(&body);
	} else if (!strncmp(target, "/modes?", 7) || !strncmp(target, "/mode?", 6)) {
		buf_t body = { 0 };
		long set = -1;
		if (query_value(target, "station", station, sizeof station) || !station[0]) {
			send_json(client, 400, "{\"error\":\"no station\"}");
			return;
		}
		if (target[5] == '?') {
			if (query_value(target, "id", text, sizeof text) || !isdigit((unsigned char)text[0])) {
				send_json(client, 400, "{\"error\":\"no mode\"}");
				return;
			}
			set = atol(text);
		}
		if (modes(s, station, set, &body))
			send_error(client, s);
		else
			send_json(client, 200, (const char *)body.data);
		buf_free(&body);
	} else if (!strncmp(target, "/delete?", 8)) {
		if (query_value(target, "station", station, sizeof station) || !station[0])
			send_json(client, 400, "{\"error\":\"no station\"}");
		else if (delete_station(s, station))
			send_error(client, s);
		else
			send_json(client, 200, "{\"ok\":true}");
	} else if (!strncmp(target, "/tired?", 7)) {
		if (query_value(target, "tid", text, sizeof text) || tired(s, atoi(text)))
			send_error(client, s);
		else
			send_json(client, 200, "{\"ok\":true}");
	} else
		send_json(client, 404, "{\"error\":\"not found\"}");
}

static int start(session_t *s, const char *ca_file, const char *state_file)
{
	memset(s, 0, sizeof *s);
	s->timeout_minutes = 240;
	s->skip_hour = 6;
	s->skip_day = 48;
	bf_init(&g_enc, (const unsigned char *)PD_ENC_KEY, strlen(PD_ENC_KEY));
	bf_init(&g_dec, (const unsigned char *)PD_DEC_KEY, strlen(PD_DEC_KEY));
	if (tls_setup(ca_file)) {
		say("TLS setup failed");
		return -1;
	}
	if (state_file && *state_file) {
		copy_text(s->state_path, sizeof s->state_path, state_file, strlen(state_file));
		say("kept sign-in: %s", state_load(s) ? "none" : s->kind);
	}
	return 0;
}

static int run_server(const char *ca_file, const char *port, const char *state_file)
{
	static session_t session;
	mbedtls_net_context listener;
	int rc;
	if (start(&session, ca_file, state_file))
		return 2;
	/* signed in before the port is opened, so that an open port answers at once; a failure is left to the
	   first request, which tries again */
	if (session.kind[0] && resume(&session))
		say("sign-in at start failed; the first request tries again");
	else if (!session.kind[0] && partner_login(&session))
		say("partner sign-in at start failed; the first request tries again");
	mbedtls_net_init(&listener);
	rc = mbedtls_net_bind(&listener, "127.0.0.1", port, MBEDTLS_NET_PROTO_TCP);
	if (rc) {
		say("cannot bind loopback port %s", port);
		return 2;
	}
	say("pdrelay listening on 127.0.0.1:%s; tokens and addresses are not logged", port);
	for (;;) {
		mbedtls_net_context client;
		mbedtls_net_init(&client);
		rc = mbedtls_net_accept(&listener, &client, NULL, 0, NULL);
		if (rc) {
			mbedtls_net_usleep(100000);
			continue;
		}
		serve_client(&client, &session);
		mbedtls_net_free(&client);
	}
}

#ifdef _WIN32
/* On the PC only, for a test: the name and password typed at the console (the password not shown), a sign-in,
   and what the service gave to keep written to the state file. */
static int console_signin(const char *ca_file, const char *state_file)
{
	static session_t session;
	static char user[512], pass[512];
	size_t n = 0;
	int c, rc;
	if (start(&session, ca_file, state_file))
		return 2;
	printf("Pandora account email: ");
	fflush(stdout);
	if (!fgets(user, sizeof user, stdin))
		return 2;
	for (n = strlen(user); n && (user[n - 1] == '\n' || user[n - 1] == '\r'); )
		user[--n] = 0;
	printf("Password (not shown): ");
	fflush(stdout);
	n = 0;
	while ((c = _getch()) != '\r' && c != '\n' && c != EOF) {
		if (c == 8) {
			if (n)
				n--;
		} else if (n + 1 < sizeof pass)
			pass[n++] = (char)c;
	}
	pass[n] = 0;
	printf("\n");
	rc = signin(&session, user, pass);
	memset(user, 0, sizeof user);
	memset(pass, 0, sizeof pass);
	if (rc)
		printf("RESULT: not signed in: %s\n", session.error);
	else
		printf("RESULT: signed in; kept for the next start: %s\n", session.kind[0] ? session.kind : "nothing");
	return rc ? 1 : 0;
}
#endif

/* One call as the kept listener, its result printed: for a probe of a call this helper does not use yet
   ("--call <method> --args <the inside of the JSON object>"). Run beside the serving helper, it signs in by
   the same kept device id and changes nothing on disk. The result is printed as Pandora gave it, cut at
   `limit` characters; a probe is for calls whose result holds no token. */
static int one_call(const char *ca_file, const char *state_file, const char *method, const char *args, int limit)
{
	static session_t session;
	buf_t reply = { 0 };
	int rc;
	if (start(&session, ca_file, state_file))
		return 2;
	rc = user_call(&session, method, args ? args : "", &reply);
	if (rc)
		printf("RESULT: refused or failed: %s (code %d)\n", session.error, session.code);
	else
		printf("RESULT: ok\n%.*s\n", limit, session.result ? session.result : "(no result)");
	buf_free(&reply);
	return rc ? 1 : 0;
}

static int selftest(void)
{
	static const unsigned char zero[8] = { 0 };
	static const char *sample = "{\"stat\":\"ok\",\"result\":{\"inner\":{\"name\":\"wrong\"},\"name\":\"A \\\"B\\\" \\u00e9\\ud83c\\udfb5\","
		"\"n\":42,\"flag\":true,\"none\":null,\"items\":[{\"k\":\"a,]}\"},{\"k\":\"b\"},[1,2],\"c\"]}}";
	bf_t b;
	buf_t hex = { 0 }, url = { 0 }, js = { 0 };
	uint32_t L = 0, R = 0;
	unsigned char clear[32];
	char text[64];
	const char *result, *e;
	int vector_ok, round_ok, json_ok, array_ok, url_ok, escape_ok, count = 0;
	bf_init(&b, zero, 8);
	bf_enc(&b, &L, &R);
	vector_ok = L == 0x4EF99745UL && R == 0x6198DD78UL;         /* the cipher's published vector for an all-zero key */
	bf_init(&b, (const unsigned char *)"a key", 5);
	round_ok = !bf_hex(&b, (const unsigned char *)"{\"x\":1234567}", 13, &hex) && hex.len == 32 &&
		bf_unhex(&b, (const char *)hex.data, clear, sizeof clear) == 16 && !memcmp(clear, "{\"x\":1234567}\0\0\0", 16);
	result = obj_get(sample, "result");
	json_ok = result && !val_text(obj_get(result, "name"), text, sizeof text) &&
		!strcmp(text, "A \"B\" \xc3\xa9\xf0\x9f\x8e\xb5") && val_long(obj_get(result, "n"), 0) == 42 &&
		val_true(obj_get(result, "flag")) && val_text(obj_get(result, "none"), text, sizeof text) == -1 &&
		!obj_get(result, "k") && !obj_get(result, "missing");
	for (e = arr_first(obj_get(result, "items")); e; e = arr_next(e))
		count++;
	e = arr_first(obj_get(result, "items"));
	array_ok = count == 4 && !val_text(obj_get(e, "k"), text, sizeof text) && !strcmp(text, "a,]}") &&
		!val_text(obj_get(arr_next(e), "k"), text, sizeof text) && !strcmp(text, "b");
	url_ok = !buf_url(&url, "a b&c/+=") && !strcmp((const char *)url.data, "a%20b%26c%2F%2B%3D");
	escape_ok = !buf_field(&js, "n", "a\"b\\c\n", 0) && !strcmp((const char *)js.data, "\"n\":\"a\\\"b\\\\c\\n\"");
	printf("selftest: cipher vector=%d cipher round trip=%d json=%d array=%d url=%d escape=%d\n", vector_ok, round_ok,
	       json_ok, array_ok, url_ok, escape_ok);
	printf("selftest: %s\n", vector_ok && round_ok && json_ok && array_ok && url_ok && escape_ok ? "PASS" : "FAIL");
	buf_free(&hex);
	buf_free(&url);
	buf_free(&js);
	return vector_ok && round_ok && json_ok && array_ok && url_ok && escape_ok ? 0 : 1;
}

int main(int argc, char **argv)
{
	const char *ca = NULL, *port = "17892", *state = NULL, *call = NULL, *call_args = NULL;
	int serve = 0, console = 0, limit = 3000, i;
	for (i = 1; i < argc; i++) {
		if (!strcmp(argv[i], "--serve"))
			serve = 1;
		else if (!strcmp(argv[i], "--call") && i + 1 < argc)
			call = argv[++i];
		else if (!strcmp(argv[i], "--args") && i + 1 < argc)
			call_args = argv[++i];
		else if (!strcmp(argv[i], "--limit") && i + 1 < argc)
			limit = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--signin"))
			console = 1;
		else if (!strcmp(argv[i], "--state") && i + 1 < argc)
			state = argv[++i];
		else if (!strcmp(argv[i], "--signin-file") && i + 1 < argc) {
			i++;
			copy_text(g_signin_file, sizeof g_signin_file, argv[i], strlen(argv[i]));
		} else if (!strcmp(argv[i], "--queue-age") && i + 1 < argc)
			g_queue_age = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--no-adverts"))
			g_adverts = 0;
		else if (!strcmp(argv[i], "--play-adverts"))
			g_play_adverts = 1;
		else if (!strcmp(argv[i], "--ca") && i + 1 < argc)
			ca = argv[++i];
		else if (!strcmp(argv[i], "--port") && i + 1 < argc)
			port = argv[++i];
		else if (!strcmp(argv[i], "--selftest"))
			return selftest();
		else {
			fprintf(stderr, "unknown or incomplete argument\n");
			return 2;
		}
	}
#ifdef _WIN32
	if (console && ca && state)
		return console_signin(ca, state);
#else
	(void)console;
#endif
	if (call && ca && state)
		return one_call(ca, state, call, call_args, limit);
	if (serve && ca)
		return run_server(ca, port, state);
	fprintf(stderr, "usage: pdrelay --serve --ca <cacert.pem> [--port 17892] [--state <file of the kept sign-in>]\n"
			"       pdrelay --selftest\n");
	return 2;
}
