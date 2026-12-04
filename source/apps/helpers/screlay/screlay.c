/* screlay.c - native SoundCloud helper for the radio: reads SoundCloud's public web API with no account (the web
   client's public id read from soundcloud.com's own scripts), serves the applet small lists on 127.0.0.1, picks the
   next track of a list, and turns a track's fMP4 HLS AAC into a plain ADTS AAC stream the radio's player decodes */
#include <ctype.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#include <errno.h>
#include <fcntl.h>
#include <netdb.h>
#include <signal.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

#include "mbedtls/ctr_drbg.h"
#include "mbedtls/entropy.h"
#include "mbedtls/net_sockets.h"
#include "mbedtls/platform.h"
#include "mbedtls/ssl.h"
#include "mbedtls/x509_crt.h"
#include "psa/crypto.h"

/* the helper's version number, MAJOR.MINOR.BUILD */
#define VERSION "0.1.2"
#define WEB_HOST "soundcloud.com"
#define API_HOST "api-v2.soundcloud.com"
#define ASSET_PREFIX "https://a-v2.sndcdn.com/assets/"
#define CHARTS_USER "https://soundcloud.com/music-charts-us"
#define AGENT "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/142.0.0.0 Safari/537.36"
#define BODY_MAX (6u << 20)   /* the largest reply read (the site's biggest script is about 1.5 MB) */
#define MAX_IDS 300           /* the tracks of a list kept for play */
#define SHOW_MAX 100          /* the tracks of a list shown */

/* ------------------------------------------------------------------------------------------------ buffers */

typedef struct {
	unsigned char *data;
	size_t len, cap;
} buf_t;

static void buf_free(buf_t *b)
{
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
	char text[4096];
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

/* one log line to stdout (the applet sends it to /tmp/screlay.log, in the radio's memory): the file is emptied when
   it passes 256 KB, so that weeks of play cannot fill the memory */
static void logf_(const char *fmt, ...)
{
	char stamp[16];
	time_t now = time(NULL);
	struct stat st;
	va_list ap;
	fflush(stdout);
	if (fstat(1, &st) == 0 && S_ISREG(st.st_mode) && st.st_size > 262144 && ftruncate(1, 0) == 0)
		printf("(log emptied at 256 KB)\n");
	strftime(stamp, sizeof stamp, "%H:%M:%S", localtime(&now));
	printf("%s ", stamp);
	va_start(ap, fmt);
	vprintf(fmt, ap);
	va_end(ap);
	printf("\n");
	fflush(stdout);
}

static int hex_value(char c)
{
	if (c >= '0' && c <= '9')
		return c - '0';
	c = (char)tolower((unsigned char)c);
	return c >= 'a' && c <= 'f' ? c - 'a' + 10 : -1;
}

static int url_encode(const char *in, char *out, size_t size)
{
	static const char hex[] = "0123456789ABCDEF";
	size_t n = 0;
	for (; *in; in++) {
		unsigned char c = (unsigned char)*in;
		int safe = isalnum(c) || c == '-' || c == '_' || c == '.' || c == '~';
		if (n + (safe ? 1 : 3) + 1 > size)
			return -1;
		if (safe) {
			out[n++] = (char)c;
		} else {
			out[n++] = '%';
			out[n++] = hex[c >> 4];
			out[n++] = hex[c & 15];
		}
	}
	out[n] = 0;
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

/* a JSON string's text, escaped, added to b in quotes */
static int buf_json_string(buf_t *b, const char *in)
{
	if (buf_puts(b, "\""))
		return -1;
	for (; *in; in++) {
		unsigned char c = (unsigned char)*in;
		if (c == '"' || c == '\\') {
			char e[3] = { '\\', (char)c, 0 };
			buf_puts(b, e);
		} else if (c < 32) {
			buf_printf(b, "\\u%04x", c);
		} else {
			buf_add(b, &c, 1);
		}
	}
	return buf_puts(b, "\"");
}

/* ------------------------------------------------------------------------------------------------ JSON */

enum { J_OBJ = 1, J_ARR, J_STR, J_NUM, J_LIT };

typedef struct {
	unsigned char type;
	int start, end;     /* a string's text without its quotes; a number's or literal's text */
	int child, next;    /* first child; next sibling (an object's children alternate key, value) */
} jnode_t;

typedef struct {
	const char *text;
	size_t len, pos;
	jnode_t *n;
	int count, cap, depth;
} jdoc_t;

static void jfree(jdoc_t *d)
{
	free(d->n);
	memset(d, 0, sizeof *d);
}

static int jnew(jdoc_t *d, int type)
{
	if (d->count == d->cap) {
		int cap = d->cap ? d->cap * 2 : 256;
		jnode_t *n = realloc(d->n, (size_t)cap * sizeof *n);
		if (!n)
			return -1;
		d->n = n;
		d->cap = cap;
	}
	d->n[d->count].type = (unsigned char)type;
	d->n[d->count].start = d->n[d->count].end = 0;
	d->n[d->count].child = d->n[d->count].next = -1;
	return d->count++;
}

static void jws(jdoc_t *d)
{
	while (d->pos < d->len && isspace((unsigned char)d->text[d->pos]))
		d->pos++;
}

static int jvalue(jdoc_t *d);

static int jstring(jdoc_t *d)
{
	int node = jnew(d, J_STR);
	if (node < 0)
		return -1;
	d->pos++;
	d->n[node].start = (int)d->pos;
	while (d->pos < d->len && d->text[d->pos] != '"') {
		if (d->text[d->pos] == '\\')
			d->pos++;
		d->pos++;
	}
	if (d->pos >= d->len)
		return -1;
	d->n[node].end = (int)d->pos;
	d->pos++;
	return node;
}

static int jcontainer(jdoc_t *d, int type)
{
	int node = jnew(d, type), last = -1;
	char close = type == J_OBJ ? '}' : ']';
	if (node < 0 || ++d->depth > 64)
		return -1;
	d->pos++;
	jws(d);
	if (d->pos < d->len && d->text[d->pos] == close) {
		d->pos++;
		d->depth--;
		return node;
	}
	for (;;) {
		int item;
		jws(d);
		if (type == J_OBJ) {
			int key;
			if (d->pos >= d->len || d->text[d->pos] != '"')
				return -1;
			key = jstring(d);
			if (key < 0)
				return -1;
			if (last < 0)
				d->n[node].child = key;
			else
				d->n[last].next = key;
			last = key;
			jws(d);
			if (d->pos >= d->len || d->text[d->pos] != ':')
				return -1;
			d->pos++;
		}
		item = jvalue(d);
		if (item < 0)
			return -1;
		if (last < 0)
			d->n[node].child = item;
		else
			d->n[last].next = item;
		last = item;
		jws(d);
		if (d->pos < d->len && d->text[d->pos] == ',') {
			d->pos++;
			continue;
		}
		if (d->pos < d->len && d->text[d->pos] == close) {
			d->pos++;
			d->depth--;
			return node;
		}
		return -1;
	}
}

static int jvalue(jdoc_t *d)
{
	char c;
	int node;
	jws(d);
	if (d->pos >= d->len)
		return -1;
	c = d->text[d->pos];
	if (c == '{')
		return jcontainer(d, J_OBJ);
	if (c == '[')
		return jcontainer(d, J_ARR);
	if (c == '"')
		return jstring(d);
	node = jnew(d, (c == '-' || isdigit((unsigned char)c)) ? J_NUM : J_LIT);
	if (node < 0)
		return -1;
	d->n[node].start = (int)d->pos;
	while (d->pos < d->len && !strchr(",}] \t\r\n", d->text[d->pos]))
		d->pos++;
	d->n[node].end = (int)d->pos;
	return d->n[node].end > d->n[node].start ? node : -1;
}

/* parse text (kept by the caller while the document is used); 0 = the root is node 0 */
static int jparse(jdoc_t *d, const char *text, size_t len)
{
	memset(d, 0, sizeof *d);
	d->text = text;
	d->len = len;
	return jvalue(d) == 0 ? 0 : -1;
}

static int jget(const jdoc_t *d, int obj, const char *key)
{
	int k;
	size_t klen = strlen(key);
	if (obj < 0 || d->n[obj].type != J_OBJ)
		return -1;
	for (k = d->n[obj].child; k >= 0; k = d->n[d->n[k].next].next) {
		int v = d->n[k].next;
		if ((size_t)(d->n[k].end - d->n[k].start) == klen && !memcmp(d->text + d->n[k].start, key, klen))
			return v;
		if (v < 0)
			break;
	}
	return -1;
}

/* a dotted path of keys ("user.username") */
static int jpath(const jdoc_t *d, int node, const char *path)
{
	char key[64];
	while (node >= 0 && *path) {
		const char *dot = strchr(path, '.');
		size_t len = dot ? (size_t)(dot - path) : strlen(path);
		copy_text(key, sizeof key, path, len);
		node = jget(d, node, key);
		path += len + (dot ? 1 : 0);
	}
	return node;
}

static void put_utf8(char *out, size_t size, size_t *n, unsigned cp)
{
	unsigned char b[4];
	int len, i;
	if (cp < 0x80) {
		b[0] = (unsigned char)cp;
		len = 1;
	} else if (cp < 0x800) {
		b[0] = (unsigned char)(0xC0 | (cp >> 6));
		b[1] = (unsigned char)(0x80 | (cp & 0x3F));
		len = 2;
	} else if (cp < 0x10000) {
		b[0] = (unsigned char)(0xE0 | (cp >> 12));
		b[1] = (unsigned char)(0x80 | ((cp >> 6) & 0x3F));
		b[2] = (unsigned char)(0x80 | (cp & 0x3F));
		len = 3;
	} else {
		b[0] = (unsigned char)(0xF0 | (cp >> 18));
		b[1] = (unsigned char)(0x80 | ((cp >> 12) & 0x3F));
		b[2] = (unsigned char)(0x80 | ((cp >> 6) & 0x3F));
		b[3] = (unsigned char)(0x80 | (cp & 0x3F));
		len = 4;
	}
	if (*n + (size_t)len + 1 > size)
		return;
	for (i = 0; i < len; i++)
		out[(*n)++] = (char)b[i];
}

static unsigned hex4(const char *p)
{
	unsigned v = 0;
	int i;
	for (i = 0; i < 4; i++) {
		int h = hex_value(p[i]);
		if (h < 0)
			return 0xFFFFFFFFu;
		v = v * 16 + (unsigned)h;
	}
	return v;
}

/* a string's text, escapes decoded (a number's or literal's text as it is); "" for null or a missing node */
static const char *jstr(const jdoc_t *d, int node, char *out, size_t size)
{
	size_t n = 0;
	int i;
	out[0] = 0;
	if (node < 0 || !size)
		return out;
	if (d->n[node].type == J_NUM || (d->n[node].type == J_LIT && d->text[d->n[node].start] != 'n')) {
		copy_text(out, size, d->text + d->n[node].start, (size_t)(d->n[node].end - d->n[node].start));
		return out;
	}
	if (d->n[node].type != J_STR)
		return out;
	for (i = d->n[node].start; i < d->n[node].end && n + 1 < size; i++) {
		char c = d->text[i];
		if (c != '\\') {
			out[n++] = c;
			continue;
		}
		c = d->text[++i];
		if (c == 'u' && i + 4 < d->n[node].end) {
			unsigned cp = hex4(d->text + i + 1);
			i += 4;
			if (cp >= 0xD800 && cp < 0xDC00 && i + 6 < d->n[node].end && d->text[i + 1] == '\\' &&
			    d->text[i + 2] == 'u') {
				unsigned lo = hex4(d->text + i + 3);
				if (lo >= 0xDC00 && lo < 0xE000) {
					cp = 0x10000 + ((cp - 0xD800) << 10) + (lo - 0xDC00);
					i += 6;
				}
			}
			if (cp != 0xFFFFFFFFu && cp)
				put_utf8(out, size, &n, cp);
		} else {
			out[n++] = c == 'n' ? ' ' : c == 't' ? ' ' : c == 'r' ? ' ' : c == 'b' || c == 'f' ? ' ' : c;
		}
	}
	out[n] = 0;
	return out;
}

static long long jnum(const jdoc_t *d, int node)
{
	char text[32];
	return node < 0 ? 0 : atoll(jstr(d, node, text, sizeof text));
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
	mbedtls_platform_dev_random = "/dev/urandom";
	psa_crypto_init();
	mbedtls_entropy_init(&entropy);
	mbedtls_ctr_drbg_init(&drbg);
	mbedtls_x509_crt_init(&ca_chain);
	mbedtls_ssl_config_init(&tls_config);
	rc = mbedtls_ctr_drbg_seed(&drbg, mbedtls_entropy_func, &entropy, (const unsigned char *)"screlay", 7);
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

#define CONNECT_MS 8000
static int net_connect_deadline(mbedtls_net_context *ctx, const char *host, const char *port, unsigned ms)
{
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
		mbedtls_net_free(ctx);
		ret = MBEDTLS_ERR_NET_CONNECT_FAILED;
	}
	freeaddrinfo(list);
	return ret;
}

/* One kept-open HTTPS connection: a track's segments come one after another from one host, and a new TLS handshake
   costs this radio's processor about a second, so the connection is used again while the server keeps it. */
typedef struct {
	mbedtls_net_context net;
	mbedtls_ssl_context ssl;
	char host[128];
	int open;
} conn_t;

static void conn_close(conn_t *c)
{
	if (c->open) {
		mbedtls_ssl_free(&c->ssl);
		mbedtls_net_free(&c->net);
	}
	c->open = 0;
	c->host[0] = 0;
}

/* a connection a forked process inherited: its socket is closed there without a word to the server */
static void conn_forget(conn_t *c)
{
	if (c->open && c->net.fd >= 0)
		close(c->net.fd);
	c->open = 0;
	c->host[0] = 0;
}

static int conn_open(conn_t *c, const char *host)
{
	int rc;
	conn_close(c);
	mbedtls_net_init(&c->net);
	mbedtls_ssl_init(&c->ssl);
	if (net_connect_deadline(&c->net, host, "443", CONNECT_MS) || mbedtls_ssl_setup(&c->ssl, &tls_config) ||
	    mbedtls_ssl_set_hostname(&c->ssl, host)) {
		mbedtls_ssl_free(&c->ssl);
		mbedtls_net_free(&c->net);
		return -1;
	}
	mbedtls_ssl_set_bio(&c->ssl, &c->net, mbedtls_net_send, mbedtls_net_recv, mbedtls_net_recv_timeout);
	while ((rc = mbedtls_ssl_handshake(&c->ssl)) != 0)
		if (rc != MBEDTLS_ERR_SSL_WANT_READ && rc != MBEDTLS_ERR_SSL_WANT_WRITE) {
			mbedtls_ssl_free(&c->ssl);
			mbedtls_net_free(&c->net);
			return -1;
		}
	copy_text(c->host, sizeof c->host, host, strlen(host));
	c->open = 1;
	return 0;
}

/* one GET on the connection; -2: the kept connection failed before any reply (worth one new connection) */
static int conn_get(conn_t *c, const char *host, const char *path, buf_t *out, int *status, char *location,
		    size_t locsize)
{
	buf_t request = { 0 };
	char headers[16384];
	size_t have = 0, body_start = 0, done_len = 0;
	long long left = -1;
	int rc, chunked = 0, server_close = 0, got_any = 0, done = 0, cstate = 0, result = -1;
	size_t cleft = 0, csize_len = 0;
	char csize[24];
	unsigned char io[16384];
	*status = 0;
	if (location && locsize)
		location[0] = 0;
	buf_printf(&request, "GET %s HTTP/1.1\r\nHost: %s\r\nUser-Agent: %s\r\nAccept: */*\r\n"
		   "Accept-Encoding: identity\r\nOrigin: https://soundcloud.com\r\nReferer: https://soundcloud.com/\r\n"
		   "Connection: keep-alive\r\n\r\n", path, host, AGENT);
	if (!request.data)
		return -1;
	for (have = 0; have < request.len;) {
		rc = mbedtls_ssl_write(&c->ssl, request.data + have, request.len - have);
		if (rc > 0)
			have += (size_t)rc;
		else if (rc != MBEDTLS_ERR_SSL_WANT_READ && rc != MBEDTLS_ERR_SSL_WANT_WRITE) {
			buf_free(&request);
			conn_close(c);
			return -2;
		}
	}
	buf_free(&request);
	have = 0;
	for (;;) {
		char *end;
		rc = mbedtls_ssl_read(&c->ssl, (unsigned char *)headers + have, sizeof headers - 1 - have);
		if (rc == MBEDTLS_ERR_SSL_WANT_READ || rc == MBEDTLS_ERR_SSL_WANT_WRITE)
			continue;
		if (rc <= 0) {          /* (the connection is not kept: what is left of a reply would be read as the next) */
			conn_close(c);
			return got_any ? -1 : -2;
		}
		got_any = 1;
		have += (size_t)rc;
		headers[have] = 0;
		end = strstr(headers, "\r\n\r\n");
		if (end) {
			body_start = (size_t)(end + 4 - headers);
			end[2] = 0;
			break;
		}
		if (have == sizeof headers - 1) {
			conn_close(c);
			return -1;
		}
	}
	{
		char *line = headers, *next;
		for (; line && *line; line = next) {
			char *end = strstr(line, "\r\n");
			next = end ? end + 2 : NULL;
			if (end)
				*end = 0;
			if (!strncmp(line, "HTTP/", 5)) {
				char *space = strchr(line, ' ');
				*status = space ? atoi(space + 1) : 0;
			} else if (!strncasecmp(line, "Content-Length:", 15)) {
				left = atoll(line + 15);
			} else if (!strncasecmp(line, "Transfer-Encoding:", 18) && strstr(line + 18, "chunked")) {
				chunked = 1;
			} else if (!strncasecmp(line, "Connection:", 11) && strstr(line + 11, "close")) {
				server_close = 1;
			} else if (location && !strncasecmp(line, "Location:", 9)) {
				const char *v = line + 9;
				while (*v == ' ')
					v++;
				copy_text(location, locsize, v, strlen(v));
			}
		}
	}
	if (left < 0 && !chunked)
		server_close = 1;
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
					if (done_len + take > BODY_MAX || buf_add(out, p + k, take))
						goto out;
					done_len += take;
					k += take;
					if (left >= 0) {
						left -= (long long)take;
						if (left == 0)
							done = 1;
					}
				} else if (cstate == 0) {
					char ch = (char)p[k++];
					if (ch == '\n') {
						csize[csize_len] = 0;
						cleft = (size_t)strtoul(csize, NULL, 16);
						csize_len = 0;
						cstate = cleft ? 1 : 3;
					} else if (ch != '\r' && csize_len < sizeof csize - 1) {
						csize[csize_len++] = ch;
					}
				} else if (cstate == 1) {
					size_t take = n - k < cleft ? n - k : cleft;
					if (done_len + take > BODY_MAX || buf_add(out, p + k, take))
						goto out;
					done_len += take;
					k += take;
					cleft -= take;
					if (!cleft)
						cstate = 2;
				} else if (cstate == 2) {
					if (p[k++] == '\n')
						cstate = 0;
				} else {        /* after the last chunk: the empty line that ends the trailers */
					if (p[k++] == '\n')
						done = 1;
				}
			}
			if (done)
				break;
			rc = mbedtls_ssl_read(&c->ssl, io, sizeof io);
			if (rc == MBEDTLS_ERR_SSL_WANT_READ || rc == MBEDTLS_ERR_SSL_WANT_WRITE) {
				n = 0;
				continue;
			}
			if (rc <= 0) {
				if (chunked || left > 0)
					goto out;
				server_close = 1;
				break;
			}
			p = io;
			n = (size_t)rc;
		}
	}
	result = 0;
out:
	if (result || server_close)
		conn_close(c);
	return result;
}

static int split_url(const char *url, char *host, size_t hsize, const char **path)
{
	const char *h, *slash;
	if (strncmp(url, "https://", 8))
		return -1;
	h = url + 8;
	slash = strchr(h, '/');
	if (!slash || (size_t)(slash - h) >= hsize)
		return -1;
	copy_text(host, hsize, h, (size_t)(slash - h));
	if (strchr(host, '@') || strchr(host, ':'))
		return -1;
	*path = slash;
	return 0;
}

/* GET an https address on the given connection (opened or changed as needed), following up to three redirects */
static int fetch_url(conn_t *c, const char *url, buf_t *out, int *status)
{
	char current[4096], host[128], location[4096];
	const char *path;
	int hops, rc;
	copy_text(current, sizeof current, url, strlen(url));
	for (hops = 0; hops < 4; hops++) {
		if (split_url(current, host, sizeof host, &path))
			return -1;
		out->len = 0;
		if (!c->open || strcmp(c->host, host)) {
			if (conn_open(c, host))
				return -1;
			rc = conn_get(c, host, path, out, status, location, sizeof location);
		} else {
			rc = conn_get(c, host, path, out, status, location, sizeof location);
			if (rc == -2) {         /* the kept connection had been closed by the server: once more, new */
				out->len = 0;
				if (conn_open(c, host))
					return -1;
				rc = conn_get(c, host, path, out, status, location, sizeof location);
			}
		}
		if (rc)
			return -1;
		if (*status >= 300 && *status < 400 && location[0]) {
			if (location[0] == '/') {
				char joined[4096];
				snprintf(joined, sizeof joined, "https://%s%s", host, location);
				copy_text(current, sizeof current, joined, strlen(joined));
			} else {
				copy_text(current, sizeof current, location, strlen(location));
			}
			continue;
		}
		return 0;
	}
	return -1;
}

/* ------------------------------------------------------------------------------------------------ the web id */

static conn_t api_conn;              /* kept open to api-v2 between the applet's requests */
static char g_client_id[64];
static char g_state_dir[512];
static time_t g_id_found;
static time_t g_id_failed;           /* when the id was last looked for and not found (0: never, or found since) */
static int g_quality = 160;          /* 160 or 96 (AAC kbit/s) */

static void state_file(char *out, size_t size, const char *name)
{
	snprintf(out, size, "%s/%s", g_state_dir[0] ? g_state_dir : "/tmp", name);
}

static int id_shape(const char *id)
{
	size_t i, n = strlen(id);
	if (n < 20 || n > 48)
		return 0;
	for (i = 0; i < n; i++)
		if (!isalnum((unsigned char)id[i]))
			return 0;
	return 1;
}

static void id_load(void)
{
	char path[600], line[80] = "";
	FILE *f;
	state_file(path, sizeof path, "webid");
	f = fopen(path, "r");
	if (!f)
		return;
	if (fgets(line, sizeof line, f)) {
		line[strcspn(line, "\r\n")] = 0;
		if (id_shape(line))
			copy_text(g_client_id, sizeof g_client_id, line, strlen(line));
	}
	fclose(f);
}

static void id_save(void)
{
	char path[600], tmp[620];
	FILE *f;
	int fd;
	if (!g_state_dir[0])
		return;
	state_file(path, sizeof path, "webid");
	snprintf(tmp, sizeof tmp, "%s.new", path);
	fd = open(tmp, O_WRONLY | O_CREAT | O_TRUNC, 0600);
	if (fd < 0)
		return;
	f = fdopen(fd, "w");
	if (!f) {
		close(fd);
		return;
	}
	fprintf(f, "%s\n", g_client_id);
	fclose(f);
	rename(tmp, path);
}

/* The public id the website's own player sends with every call, read from the site's scripts as the site loads
   them: the home page names its scripts; the id is in one of them (the last one). Kept in memory and in
   the state folder, never in a log. */
static int id_discover(void)
{
	conn_t c = { 0 };
	buf_t page = { 0 }, script = { 0 };
	char urls[16][256];
	int n = 0, status = 0, i, found = 0;
	const char *p;
	g_id_found = time(NULL);
	if (fetch_url(&c, "https://" WEB_HOST "/", &page, &status) || status != 200) {
		logf_("web id: the home page did not load (HTTP %d)", status);
		goto out;
	}
	for (p = (const char *)page.data; (p = strstr(p, ASSET_PREFIX)) != NULL && n < 16;) {
		const char *end = strchr(p, '"');
		if (!end)
			break;
		if ((size_t)(end - p) < sizeof urls[0] && end - p > 4 && !strncmp(end - 3, ".js", 3))
			copy_text(urls[n++], sizeof urls[0], p, (size_t)(end - p));
		p = end;
	}
	for (i = n - 1; i >= 0 && !found; i--) {
		const char *s;
		script.len = 0;
		if (fetch_url(&c, urls[i], &script, &status) || status != 200)
			continue;
		for (s = (const char *)script.data; (s = strstr(s, "client_id")) != NULL; s += 9) {
			const char *q = s + 9;
			char id[64];
			size_t len = 0;
			while (*q == ' ' || *q == ':' || *q == '=')
				q++;
			if (*q != '"')
				continue;
			q++;
			while (isalnum((unsigned char)q[len]) && len < sizeof id - 1)
				len++;
			if (q[len] != '"')
				continue;
			copy_text(id, sizeof id, q, len);
			if (id_shape(id)) {
				copy_text(g_client_id, sizeof g_client_id, id, len);
				found = 1;
				break;
			}
		}
	}
	logf_("web id: %s (%d scripts named)", found ? "found" : "NOT found", n);
	if (found)
		id_save();
out:
	conn_close(&c);
	buf_free(&page);
	buf_free(&script);
	return found ? 0 : -1;
}

/* A GET of api-v2 (path with its query, without the id); a refusal (401, 403) reads the id again once. */
static int api_get(const char *path_query, buf_t *out, int *status)
{
	char url[4096];
	int attempt;
	for (attempt = 0; attempt < 2; attempt++) {
		if (!g_client_id[0]) {
			/* not found a moment ago: not looked for again for a minute (the look reads the site's home page
			   and its scripts, megabytes of them) */
			if (g_id_failed && time(NULL) - g_id_failed < 60)
				return -1;
			if (id_discover()) {
				g_id_failed = time(NULL);
				return -1;
			}
			g_id_failed = 0;
		}
		snprintf(url, sizeof url, "https://" API_HOST "%s%sclient_id=%s&app_locale=en", path_query,
			 strchr(path_query, '?') ? "&" : "?", g_client_id);
		out->len = 0;
		if (fetch_url(&api_conn, url, out, status))
			return -1;
		if ((*status == 401 || *status == 403) && attempt == 0 && time(NULL) - g_id_found > 30) {
			logf_("api: refused (HTTP %d); reading the web id again", *status);
			g_client_id[0] = 0;
			continue;
		}
		return 0;
	}
	return 0;
}

static int api_json(const char *path_query, buf_t *body, jdoc_t *doc)
{
	int status = 0;
	if (api_get(path_query, body, &status) || status != 200 || !body->data) {
		char shown[160];
		copy_text(shown, sizeof shown, path_query, strcspn(path_query, "?"));
		logf_("api %s: HTTP %d", shown, status);
		return -1;
	}
	if (jparse(doc, (const char *)body->data, body->len)) {
		logf_("api: reply not JSON");
		jfree(doc);
		return -1;
	}
	return 0;
}

/* ------------------------------------------------------------------------------------------------ tracks */

typedef struct {
	long long id;
	char title[256], artist[192], art[384], genre[64];
	long long ms;
	int ok;     /* playable here: allowed, not a preview, an unencrypted AAC HLS stream */
} track_t;

/* the cover at the size Now Playing shows (Small Art draws 143 pixels): SoundCloud's 200 pixel picture */
static void art_sized(char *art, size_t size)
{
	char *large = strstr(art, "-large.");
	if (large && strlen(art) + 16 < size) {
		char tail[64];
		copy_text(tail, sizeof tail, large + 6, strlen(large + 6));
		snprintf(large, size - (size_t)(large - art), "-t200x200%s", tail);
	}
}

static int track_ok(const jdoc_t *d, int t)
{
	char policy[32], text[96];
	int list = jpath(d, t, "media.transcodings"), x;
	jstr(d, jget(d, t, "policy"), policy, sizeof policy);
	if (!strcmp(policy, "BLOCK") || !strcmp(policy, "SNIP"))
		return 0;
	if (list < 0 || d->n[list].type != J_ARR)
		return 0;
	for (x = d->n[list].child; x >= 0; x = d->n[x].next) {
		if (strcmp(jstr(d, jpath(d, x, "format.protocol"), text, sizeof text), "hls"))
			continue;
		if (strncmp(jstr(d, jpath(d, x, "format.mime_type"), text, sizeof text), "audio/mp4", 9))
			continue;
		if (!strcmp(jstr(d, jget(d, x, "snipped"), text, sizeof text), "true"))
			continue;
		return 1;
	}
	return 0;
}

static int track_from(const jdoc_t *d, int t, track_t *out)
{
	char kind[32];
	memset(out, 0, sizeof *out);
	if (t < 0 || d->n[t].type != J_OBJ)
		return -1;
	jstr(d, jget(d, t, "kind"), kind, sizeof kind);
	if (strcmp(kind, "track"))
		return -1;
	out->id = jnum(d, jget(d, t, "id"));
	jstr(d, jget(d, t, "title"), out->title, sizeof out->title);
	jstr(d, jpath(d, t, "publisher_metadata.artist"), out->artist, sizeof out->artist);
	if (!out->artist[0])
		jstr(d, jpath(d, t, "user.username"), out->artist, sizeof out->artist);
	jstr(d, jget(d, t, "artwork_url"), out->art, sizeof out->art);
	if (!out->art[0])
		jstr(d, jpath(d, t, "user.avatar_url"), out->art, sizeof out->art);
	art_sized(out->art, sizeof out->art);
	jstr(d, jget(d, t, "genre"), out->genre, sizeof out->genre);
	out->ms = jnum(d, jget(d, t, "full_duration"));
	if (!out->ms)
		out->ms = jnum(d, jget(d, t, "duration"));
	out->ok = out->title[0] ? track_ok(d, t) : 0;
	return out->id > 0 ? 0 : -1;
}

/* The tracks of a list: a playlist gives its first few tracks whole and the rest as ids only; those are asked for
   in groups of 50, as the website asks (/tracks?ids=). `ids`/`count` in, `tracks` out in the same order. */
static int tracks_fill(const long long *ids, int count, track_t *tracks)
{
	int i, start;
	for (start = 0; start < count; start += 50) {
		buf_t body = { 0 }, q = { 0 };
		jdoc_t d;
		int end = start + 50 < count ? start + 50 : count, x;
		buf_puts(&q, "/tracks?ids=");
		for (i = start; i < end; i++)
			buf_printf(&q, "%s%lld", i > start ? "%2C" : "", ids[i]);
		if (api_json((const char *)q.data, &body, &d) == 0) {
			int got = 0, playable = 0;
			if (d.n[0].type == J_ARR)
				for (x = d.n[0].child; x >= 0; x = d.n[x].next) {
					track_t t;
					if (track_from(&d, x, &t))
						continue;
					got++;
					playable += t.ok;
					for (i = start; i < end; i++)
						if (ids[i] == t.id)
							tracks[i] = t;
				}
			if (end - start > 2)
				logf_("tracks: %d asked, %d answered, %d playable (reply type %d, %u bytes)", end - start, got,
				      playable, d.n[0].type, (unsigned)body.len);
			jfree(&d);
		}
		buf_free(&body);
		buf_free(&q);
	}
	return 0;
}

/* ------------------------------------------------------------------------------------------------ lists */

/* What a list id names ("sid"):
     home                      Discover's sections (the website's /mixed-selections)
     charts                    the chart playlists of the user music-charts-us
     pl:<id>                   a playlist's tracks
     sys:<urn>                 a system playlist's tracks (Trending by genre)
     user:<id>                 an artist's tracks; top:<id> their popular tracks; upl:<id> their playlists
     rel:<track id>            the tracks related to a track
     st:<track id>             a track, then the tracks related to it (a "station")
     q:t:<text>, q:u:<text>, q:p:<text>   a search for tracks, artists, playlists
   A list played from a chosen track adds "@<track id>" (only for playing). */

typedef struct {
	int kind;          /* 't' track, 'p' playlist, 'u' artist */
	char id[160], title[256], sub[192], art[384];
	long long ms;
	int count, ok;
} row_t;

typedef struct {
	row_t *rows;
	int count, cap;
	char title[256];
	long long ids[MAX_IDS];   /* the tracks of a track list, for play */
	int nids;
	int total;                /* the tracks SoundCloud counts in the list (those that do not play here included) */
} list_t;

/* improvement B: the track list last loaded, kept a quarter of an hour, so that playing the list just shown does not
   load it (and ask about every one of its tracks) a second time */
static struct {
	char sid[200];
	long long ids[MAX_IDS];
	int nids;
	time_t at;
} shown;

static void list_free(list_t *l)
{
	free(l->rows);
	memset(l, 0, sizeof *l);
}

static row_t *list_row(list_t *l)
{
	if (l->count == l->cap) {
		int cap = l->cap ? l->cap * 2 : 32;
		row_t *r = realloc(l->rows, (size_t)cap * sizeof *r);
		if (!r)
			return NULL;
		l->rows = r;
		l->cap = cap;
	}
	memset(&l->rows[l->count], 0, sizeof l->rows[0]);
	return &l->rows[l->count++];
}

static void add_track_row(list_t *l, const track_t *t)
{
	row_t *r;
	if (!t->ok || l->count >= SHOW_MAX)
		return;
	r = list_row(l);
	if (!r)
		return;
	r->kind = 't';
	snprintf(r->id, sizeof r->id, "%lld", t->id);
	copy_text(r->title, sizeof r->title, t->title, strlen(t->title));
	copy_text(r->sub, sizeof r->sub, t->artist, strlen(t->artist));
	copy_text(r->art, sizeof r->art, t->art, strlen(t->art));
	r->ms = t->ms;
	r->ok = 1;
}

/* a playlist, system playlist, or artist object as a row */
static void add_item_row(list_t *l, const jdoc_t *d, int x)
{
	char kind[32], urn[160];
	row_t *r;
	jstr(d, jget(d, x, "kind"), kind, sizeof kind);
	if (!strcmp(kind, "track")) {
		track_t t;
		if (!track_from(d, x, &t))
			add_track_row(l, &t);
		return;
	}
	r = list_row(l);
	if (!r)
		return;
	if (!strcmp(kind, "playlist")) {
		r->kind = 'p';
		snprintf(r->id, sizeof r->id, "pl:%lld", jnum(d, jget(d, x, "id")));
		jstr(d, jpath(d, x, "user.username"), r->sub, sizeof r->sub);
		r->count = (int)jnum(d, jget(d, x, "track_count"));
	} else if (!strcmp(kind, "system-playlist")) {
		r->kind = 'p';
		jstr(d, jget(d, x, "urn"), urn, sizeof urn);
		snprintf(r->id, sizeof r->id, "sys:%s", urn);
		jstr(d, jget(d, x, "short_description"), r->sub, sizeof r->sub);
		r->count = (int)jnum(d, jget(d, x, "track_count"));
	} else if (!strcmp(kind, "user")) {
		r->kind = 'u';
		snprintf(r->id, sizeof r->id, "user:%lld", jnum(d, jget(d, x, "id")));
		jstr(d, jget(d, x, "username"), r->title, sizeof r->title);
		jstr(d, jget(d, x, "city"), r->sub, sizeof r->sub);
		r->count = (int)jnum(d, jget(d, x, "track_count"));
		jstr(d, jget(d, x, "avatar_url"), r->art, sizeof r->art);
		return;
	} else {
		l->count--;
		return;
	}
	jstr(d, jget(d, x, "title"), r->title, sizeof r->title);
	jstr(d, jget(d, x, "artwork_url"), r->art, sizeof r->art);
	if (!r->title[0])
		l->count--;
}

/* a reply's "collection" (or the reply itself when it is an array) */
static int collection_of(const jdoc_t *d)
{
	int c = d->n[0].type == J_ARR ? 0 : jget(d, 0, "collection");
	return c >= 0 && d->n[c].type == J_ARR ? c : -1;
}

/* the tracks of a reply that holds them ("tracks" of a playlist, or a collection of tracks), filled in */
static int load_tracks(const jdoc_t *d, int arr, list_t *l)
{
	track_t *tracks;
	long long ids[MAX_IDS];
	int n = 0, i, x, missing = 0;
	for (x = d->n[arr].child; x >= 0 && n < MAX_IDS; x = d->n[x].next) {
		int t = d->n[x].type == J_OBJ && jget(d, x, "track") >= 0 ? jget(d, x, "track") : x;
		long long id = jnum(d, jget(d, t, "id"));
		if (id > 0)
			ids[n++] = id;
	}
	tracks = calloc((size_t)(n ? n : 1), sizeof *tracks);
	if (!tracks)
		return -1;
	i = 0;
	for (x = d->n[arr].child; x >= 0 && i < n; x = d->n[x].next) {
		int t = d->n[x].type == J_OBJ && jget(d, x, "track") >= 0 ? jget(d, x, "track") : x;
		if (jnum(d, jget(d, t, "id")) <= 0)
			continue;
		if (jget(d, t, "title") < 0 || track_from(d, t, &tracks[i]))
			missing = 1;
		i++;
	}
	if (missing) {
		long long need[MAX_IDS];
		int map[MAX_IDS], m = 0, k;
		track_t *got;
		for (i = 0; i < n; i++)
			if (!tracks[i].id) {
				need[m] = ids[i];
				map[m++] = i;
			}
		got = calloc((size_t)(m ? m : 1), sizeof *got);
		if (got) {
			tracks_fill(need, m, got);
			for (k = 0; k < m; k++)
				tracks[map[k]] = got[k];
			free(got);
		}
	}
	l->nids = 0;
	l->total = n;
	for (i = 0; i < n; i++) {
		if (tracks[i].ok && l->nids < MAX_IDS)
			l->ids[l->nids++] = tracks[i].id;
		add_track_row(l, &tracks[i]);
	}
	free(tracks);
	return 0;
}

static int load_list(const char *sid, list_t *l)
{
	buf_t body = { 0 };
	jdoc_t d;
	char path[1024], enc[600];
	int rc = -1, arr;
	memset(l, 0, sizeof *l);
	if (!strcmp(sid, "home")) {
		return -1;      /* sections: load_home */
	} else if (!strcmp(sid, "charts")) {
		long long uid;
		url_encode(CHARTS_USER, enc, sizeof enc);
		snprintf(path, sizeof path, "/resolve?url=%s", enc);
		if (api_json(path, &body, &d))
			goto out;
		uid = jnum(&d, jget(&d, 0, "id"));
		jfree(&d);
		snprintf(path, sizeof path, "/users/%lld/playlists_without_albums?limit=50", uid);
		snprintf(l->title, sizeof l->title, "Charts");
	} else if (!strncmp(sid, "pl:", 3)) {
		snprintf(path, sizeof path, "/playlists/%lld?representation=full", atoll(sid + 3));
	} else if (!strncmp(sid, "sys:", 4)) {
		url_encode(sid + 4, enc, sizeof enc);
		snprintf(path, sizeof path, "/system-playlists/%s", enc);
	} else if (!strncmp(sid, "user:", 5)) {
		snprintf(path, sizeof path, "/users/%lld/tracks?limit=50&linked_partitioning=1", atoll(sid + 5));
	} else if (!strncmp(sid, "top:", 4)) {
		snprintf(path, sizeof path, "/users/%lld/toptracks?limit=50&linked_partitioning=1", atoll(sid + 4));
	} else if (!strncmp(sid, "upl:", 4)) {
		snprintf(path, sizeof path, "/users/%lld/playlists_without_albums?limit=50", atoll(sid + 4));
	} else if (!strncmp(sid, "rel:", 4) || !strncmp(sid, "st:", 3)) {
		snprintf(path, sizeof path, "/tracks/%lld/related?limit=50", atoll(strchr(sid, ':') + 1));
	} else if (!strncmp(sid, "q:", 2) && strlen(sid) > 4 && sid[3] == ':') {
		const char *what = sid[2] == 'u' ? "users" : sid[2] == 'p' ? "playlists_without_albums" : "tracks";
		url_encode(sid + 4, enc, sizeof enc);
		snprintf(path, sizeof path, "/search/%s?q=%s&limit=40", what, enc);
	} else {
		return -1;
	}
	if (api_json(path, &body, &d))
		goto out;
	if (!l->title[0])
		jstr(&d, jget(&d, 0, "title"), l->title, sizeof l->title);
	arr = jget(&d, 0, "tracks");
	if (arr < 0)
		arr = collection_of(&d);
	if (arr >= 0) {
		int first = d.n[arr].child, track_list = 1;
		if (first >= 0) {
			char kind[32];
			int t = jget(&d, first, "track") >= 0 ? jget(&d, first, "track") : first;
			jstr(&d, jget(&d, t, "kind"), kind, sizeof kind);
			track_list = !strcmp(kind, "track") || (jget(&d, t, "id") >= 0 && jget(&d, t, "kind") < 0);
		}
		if (track_list) {
			long long counted = jnum(&d, jget(&d, 0, "track_count"));
			rc = load_tracks(&d, arr, l);
			if (!rc && counted > l->total && counted < 100000)
				l->total = (int)counted;
		} else {
			int x;
			for (x = first; x >= 0 && l->count < SHOW_MAX; x = d.n[x].next)
				add_item_row(l, &d, x);
			rc = 0;
		}
	}
	/* a station: the chosen track first */
	if (!rc && !strncmp(sid, "st:", 3)) {
		long long first = atoll(sid + 3);
		int i;
		for (i = 0; i < l->nids && l->ids[i] != first; i++)
			;
		if (i == l->nids) {
			if (l->nids == MAX_IDS)
				l->nids--;
			memmove(l->ids + 1, l->ids, (size_t)l->nids * sizeof l->ids[0]);
			l->ids[0] = first;
			l->nids++;
		}
	}
	if (!rc && l->nids && strlen(sid) < sizeof shown.sid) {
		copy_text(shown.sid, sizeof shown.sid, sid, strlen(sid));
		memcpy(shown.ids, l->ids, (size_t)l->nids * sizeof l->ids[0]);
		shown.nids = l->nids;
		shown.at = time(NULL);
	}
	jfree(&d);
out:
	buf_free(&body);
	return rc;
}

/* Discover: {"sections":[{"t":title,"items":[rows]}]} */
static int load_home(buf_t *reply)
{
	buf_t body = { 0 };
	jdoc_t d;
	int arr, s;
	if (api_json("/mixed-selections?limit=10&linked_partitioning=1", &body, &d)) {
		buf_free(&body);
		return -1;
	}
	buf_puts(reply, "{\"sections\":[");
	arr = collection_of(&d);
	for (s = arr >= 0 ? d.n[arr].child : -1; s >= 0; s = d.n[s].next) {
		char title[256];
		list_t l;
		int items = jpath(&d, s, "items.collection"), x, i, any = 0;
		jstr(&d, jget(&d, s, "title"), title, sizeof title);
		if (!title[0] || items < 0)
			continue;
		memset(&l, 0, sizeof l);
		for (x = d.n[items].child; x >= 0; x = d.n[x].next)
			add_item_row(&l, &d, x);
		if (reply->data[reply->len - 1] == '}')
			buf_puts(reply, ",");
		buf_puts(reply, "{\"t\":");
		buf_json_string(reply, title);
		buf_puts(reply, ",\"items\":[");
		for (i = 0; i < l.count; i++) {
			row_t *r = &l.rows[i];
			if (any++)
				buf_puts(reply, ",");
			buf_printf(reply, "{\"k\":\"%c\",\"id\":", r->kind);
			buf_json_string(reply, r->id);
			buf_puts(reply, ",\"t\":");
			buf_json_string(reply, r->title);
			buf_puts(reply, ",\"s\":");
			buf_json_string(reply, r->sub);
			buf_printf(reply, ",\"n\":%d}", r->count);
		}
		buf_puts(reply, "]}");
		list_free(&l);
	}
	buf_puts(reply, "]}");
	jfree(&d);
	buf_free(&body);
	return 0;
}

static void list_json(const list_t *l, buf_t *reply)
{
	int i;
	buf_puts(reply, "{\"title\":");
	buf_json_string(reply, l->title);
	buf_printf(reply, ",\"total\":%d,\"items\":[", l->total);
	for (i = 0; i < l->count; i++) {
		const row_t *r = &l->rows[i];
		if (i)
			buf_puts(reply, ",");
		buf_printf(reply, "{\"k\":\"%c\",\"id\":", r->kind);
		buf_json_string(reply, r->id);
		buf_puts(reply, ",\"t\":");
		buf_json_string(reply, r->title);
		buf_puts(reply, ",\"s\":");
		buf_json_string(reply, r->sub);
		buf_printf(reply, ",\"n\":%d,\"d\":%lld}", r->count, r->ms / 1000);
	}
	buf_puts(reply, "]}");
}

/* ------------------------------------------------------------------------------------------------ play order */

/* The list being played: its tracks, the place in it, and what has been played (so that the related tracks that
   follow the list's end do not repeat it). */
static struct {
	char sid[200];
	long long ids[MAX_IDS];
	int nids, idx;
	long long played[64];
	int nplayed;
} play;

static int was_played(long long id)
{
	int i;
	for (i = 0; i < play.nplayed; i++)
		if (play.played[i] == id)
			return 1;
	return 0;
}

static void mark_played(long long id)
{
	if (was_played(id))
		return;
	if (play.nplayed == 64) {
		memmove(play.played, play.played + 1, 63 * sizeof play.played[0]);
		play.nplayed--;
	}
	play.played[play.nplayed++] = id;
}

/* where a list id's "@<track>" starts: its last "@", and only when a track's number and nothing else follows it (a
   search's text may hold an "@" of its own); NULL when the id names no track */
static const char *start_mark(const char *sid)
{
	const char *at = strrchr(sid, '@'), *p;
	if (!at || !at[1])
		return NULL;
	for (p = at + 1; *p; p++)
		if (!isdigit((unsigned char)*p))
			return NULL;
	return at;
}

/* the track to play after `last` (0: the list's first, or its chosen track); the list's end goes on with the
   tracks related to the last one played */
static int next_track(const char *sid_in, long long last, track_t *out, track_t *after)
{
	char sid[200];
	const char *at = start_mark(sid_in);
	long long start = at ? atoll(at + 1) : 0;
	int i, tries;
	copy_text(sid, sizeof sid, sid_in, at ? (size_t)(at - sid_in) : strlen(sid_in));
	if (strcmp(play.sid, sid_in) || !last) {
		if (!strcmp(shown.sid, sid) && shown.nids && time(NULL) - shown.at < 900) {
			memcpy(play.ids, shown.ids, (size_t)shown.nids * sizeof shown.ids[0]);
			play.nids = shown.nids;
		} else {
			list_t l;
			if (load_list(sid, &l) || !l.nids) {
				list_free(&l);
				return -1;
			}
			memcpy(play.ids, l.ids, (size_t)l.nids * sizeof l.ids[0]);
			play.nids = l.nids;
			list_free(&l);
		}
		copy_text(play.sid, sizeof play.sid, sid_in, strlen(sid_in));
		play.idx = 0;
		play.nplayed = 0;
		if (start)
			for (i = 0; i < play.nids; i++)
				if (play.ids[i] == start)
					play.idx = i;
		if (last) {
			for (i = 0; i < play.nids; i++)
				if (play.ids[i] == last)
					play.idx = i + 1;
		}
	} else {
		for (i = 0; i < play.nids; i++)
			if (play.ids[i] == last)
				break;
		play.idx = i < play.nids ? i + 1 : play.idx + 1;
	}
	if (last)
		mark_played(last);
	for (tries = 0; tries < 3; tries++) {
		while (play.idx < play.nids) {
			long long pick[2];
			track_t got[2];
			int k = 1;
			pick[0] = play.ids[play.idx];
			if (play.idx + 1 < play.nids)
				pick[k++] = play.ids[play.idx + 1];
			memset(got, 0, sizeof got);
			tracks_fill(pick, k, got);
			if (got[0].ok && !(tries && was_played(got[0].id))) {
				*out = got[0];
				memset(after, 0, sizeof *after);
				if (k == 2)
					*after = got[1];
				return 0;
			}
			play.idx++;
		}
		/* the end of the list: the tracks related to the last one played */
		{
			char rel[48];
			list_t l;
			long long seed = last ? last : (play.nids ? play.ids[play.nids - 1] : 0);
			if (!seed)
				return -1;
			snprintf(rel, sizeof rel, "rel:%lld", seed);
			if (load_list(rel, &l) || !l.nids) {
				list_free(&l);
				return -1;
			}
			play.nids = 0;
			for (i = 0; i < l.nids; i++)
				if (!was_played(l.ids[i]))
					play.ids[play.nids++] = l.ids[i];
			play.idx = 0;
			list_free(&l);
			logf_("list over: %d related tracks follow", play.nids);
		}
	}
	return -1;
}

/* ------------------------------------------------------------------------------------------------ audio */

typedef struct {
	int profile, sfi, channels;
	unsigned default_size;
} aac_cfg_t;

static unsigned be32(const unsigned char *p)
{
	return ((unsigned)p[0] << 24) | ((unsigned)p[1] << 16) | ((unsigned)p[2] << 8) | p[3];
}

/* the boxes inside [p, p+len): calls back with each box's type and contents */
static const unsigned char *box_find(const unsigned char *p, size_t len, const char *type, size_t *out_len)
{
	size_t off = 0;
	while (off + 8 <= len) {
		size_t size = be32(p + off), head = 8;
		if (size == 1 && off + 16 <= len) {
			unsigned long long big = ((unsigned long long)be32(p + off + 8) << 32) | be32(p + off + 12);
			if (big > len - off)
				return NULL;
			size = (size_t)big;
			head = 16;
		} else if (size == 0) {
			size = len - off;
		}
		if (size < head || size > len - off)
			return NULL;
		if (!memcmp(p + off + 4, type, 4)) {
			*out_len = size - head;
			return p + off + head;
		}
		off += size;
	}
	return NULL;
}

/* a descriptor's length (MPEG-4 Systems: 1 to 4 bytes of 7 bits) */
static int desc_len(const unsigned char **p, const unsigned char *end, size_t *len)
{
	int i;
	*len = 0;
	for (i = 0; i < 4 && *p < end; i++) {
		unsigned char b = *(*p)++;
		*len = (*len << 7) | (b & 0x7F);
		if (!(b & 0x80))
			return 0;
	}
	return -1;
}

/* the init segment: the AudioSpecificConfig in esds (profile, rate, channels) and trex's default sample size */
static int parse_init(const unsigned char *data, size_t len, aac_cfg_t *cfg)
{
	const unsigned char *esds = NULL, *p, *end, *trex;
	size_t i, l = 0, n;
	memset(cfg, 0, sizeof *cfg);
	for (i = 0; i + 8 < len; i++)
		if (!memcmp(data + i + 4, "esds", 4)) {
			size_t size = be32(data + i);
			if (size >= 12 && size <= len - i) {
				esds = data + i + 12;      /* past size, type, version and flags */
				l = size - 12;
			}
			break;
		}
	if (!esds)
		return -1;
	p = esds;
	end = esds + l;
	if (p >= end || *p++ != 0x03 || desc_len(&p, end, &n) || p + 3 > end)
		return -1;
	{
		unsigned char flags = p[2];
		p += 3;
		if (flags & 0x80)
			p += 2;
		if (flags & 0x40) {
			if (p >= end)
				return -1;
			p += 1 + *p;
		}
		if (flags & 0x20)
			p += 2;
	}
	if (p >= end || *p++ != 0x04 || desc_len(&p, end, &n) || p + 13 > end)
		return -1;
	if (p[0] != 0x40)              /* MPEG-4 audio */
		return -1;
	p += 13;
	if (p >= end || *p++ != 0x05 || desc_len(&p, end, &n) || n < 2 || p + 2 > end)
		return -1;
	{
		int aot = p[0] >> 3;
		cfg->sfi = ((p[0] & 7) << 1) | (p[1] >> 7);
		cfg->channels = (p[1] >> 3) & 15;
		if (aot < 1 || aot > 4 || cfg->sfi > 12 || cfg->channels < 1 || cfg->channels > 2)
			return -1;
		cfg->profile = aot - 1;
	}
	trex = NULL;
	for (i = 0; i + 8 < len; i++)
		if (!memcmp(data + i + 4, "trex", 4)) {
			size_t size = be32(data + i);
			if (size >= 32 && size <= len - i)
				trex = data + i + 8;
			break;
		}
	if (trex)
		cfg->default_size = be32(trex + 16);
	return 0;
}

static int send_all_fd(int fd, const unsigned char *data, size_t len)
{
	size_t done = 0;
	while (done < len) {
		ssize_t rc = send(fd, data + done, len - done, MSG_NOSIGNAL);
		if (rc <= 0) {
			if (rc < 0 && errno == EINTR)
				continue;
			return -1;
		}
		done += (size_t)rc;
	}
	return 0;
}

/* One media segment (moof + mdat pairs): every sample becomes an ADTS frame, written to fd through `out`. */
static int segment_to_adts(const unsigned char *data, size_t len, const aac_cfg_t *cfg, buf_t *out, int *frames)
{
	size_t off = 0;
	while (off + 8 <= len) {
		size_t size = be32(data + off), traf_len, tfhd_len, trun_len;
		const unsigned char *moof = data + off, *traf, *tfhd, *trun;
		unsigned tf_flags, tr_flags, count, def_size = cfg->default_size, k;
		long long data_off = 0;
		const unsigned char *q;
		size_t pos;
		if (size < 8 || size > len - off)
			return -1;
		if (memcmp(moof + 4, "moof", 4)) {
			off += size;
			continue;
		}
		traf = box_find(moof + 8, size - 8, "traf", &traf_len);
		if (!traf)
			return -1;
		tfhd = box_find(traf, traf_len, "tfhd", &tfhd_len);
		trun = box_find(traf, traf_len, "trun", &trun_len);
		if (!tfhd || !trun || tfhd_len < 8 || trun_len < 8)
			return -1;
		tf_flags = be32(tfhd) & 0xFFFFFF;
		q = tfhd + 8;
		if (tf_flags & 0x01)
			q += 8;
		if (tf_flags & 0x02)
			q += 4;
		if (tf_flags & 0x08)
			q += 4;
		if (tf_flags & 0x10) {
			if (q + 4 > tfhd + tfhd_len)
				return -1;
			def_size = be32(q);
		}
		tr_flags = be32(trun) & 0xFFFFFF;
		count = be32(trun + 4);
		q = trun + 8;
		if (trun_len < 8 + ((tr_flags & 0x01) ? 4u : 0u) + ((tr_flags & 0x04) ? 4u : 0u))
			return -1;
		if (tr_flags & 0x01) {
			data_off = (long long)(int)be32(q);
			q += 4;
		}
		if (tr_flags & 0x04)
			q += 4;
		if (count > 100000)
			return -1;
		/* samples start at moof + data_offset (default-base-is-moof); without an offset, at the mdat's contents */
		if (tr_flags & 0x01) {
			long long at = (long long)off + data_off;
			if (at < 0 || (unsigned long long)at > len)
				return -1;
			pos = (size_t)at;
		} else {
			size_t mdat = off + size;
			if (mdat + 8 > len || memcmp(data + mdat + 4, "mdat", 4))
				return -1;
			pos = mdat + 8;
		}
		for (k = 0; k < count; k++) {
			unsigned sample = def_size;
			unsigned char head[7];
			size_t frame;
			if (tr_flags & 0x100)
				q += 4;
			if (tr_flags & 0x200) {
				if (q + 4 > trun + trun_len)
					return -1;
				sample = be32(q);
				q += 4;
			}
			if (tr_flags & 0x400)
				q += 4;
			if (tr_flags & 0x800)
				q += 4;
			if (q > trun + trun_len || !sample || sample > 8000 || sample > len - pos)
				return -1;
			frame = sample + 7;
			head[0] = 0xFF;
			head[1] = 0xF1;
			head[2] = (unsigned char)((cfg->profile << 6) | (cfg->sfi << 2) | ((cfg->channels >> 2) & 1));
			head[3] = (unsigned char)(((cfg->channels & 3) << 6) | ((frame >> 11) & 3));
			head[4] = (unsigned char)((frame >> 3) & 0xFF);
			head[5] = (unsigned char)(((frame & 7) << 5) | 0x1F);
			head[6] = 0xFC;
			if (buf_add(out, head, 7) || buf_add(out, data + pos, sample))
				return -1;
			pos += sample;
			(*frames)++;
		}
		off += size;
	}
	return 0;
}

/* the stream address of a track (a short-lived playlist address) at the chosen quality */
static int stream_playlist(long long id, char *url, size_t size)
{
	buf_t body = { 0 }, body2 = { 0 };
	jdoc_t d, d2;
	char path[96], auth[2048], want[16], best[2048] = "", text[2048], q[4096];
	int list, x, status = 0, rc = -1;
	snprintf(path, sizeof path, "/tracks/%lld", id);
	if (api_json(path, &body, &d))
		goto out;
	jstr(&d, jget(&d, 0, "track_authorization"), auth, sizeof auth);
	snprintf(want, sizeof want, "aac_%dk", g_quality);
	list = jpath(&d, 0, "media.transcodings");
	for (x = list >= 0 ? d.n[list].child : -1; x >= 0; x = d.n[x].next) {
		char preset[32], proto[32], mime[64], snipped[8];
		jstr(&d, jget(&d, x, "preset"), preset, sizeof preset);
		jstr(&d, jpath(&d, x, "format.protocol"), proto, sizeof proto);
		jstr(&d, jpath(&d, x, "format.mime_type"), mime, sizeof mime);
		jstr(&d, jget(&d, x, "snipped"), snipped, sizeof snipped);
		if (strcmp(proto, "hls") || strncmp(mime, "audio/mp4", 9) || !strcmp(snipped, "true"))
			continue;
		jstr(&d, jget(&d, x, "url"), text, sizeof text);
		if (!best[0] || !strcmp(preset, want))
			copy_text(best, sizeof best, text, strlen(text));
	}
	jfree(&d);
	if (!best[0] || strncmp(best, "https://" API_HOST "/", 8 + strlen(API_HOST) + 1)) {
		logf_("track %lld: no plain AAC stream", id);
		goto out;
	}
	{
		char enc[2100];
		url_encode(auth, enc, sizeof enc);
		snprintf(q, sizeof q, "%s?track_authorization=%s", best + 8 + strlen(API_HOST), enc);
	}
	if (api_get(q, &body2, &status) || status != 200 || jparse(&d2, (const char *)body2.data, body2.len)) {
		logf_("track %lld: stream address refused (HTTP %d)", id, status);
		goto out;
	}
	jstr(&d2, jget(&d2, 0, "url"), url, size);
	jfree(&d2);
	rc = url[0] ? 0 : -1;
out:
	buf_free(&body);
	buf_free(&body2);
	return rc;
}

typedef struct {
	char init[2048];
	char **seg;
	int nseg;
} playlist_t;

static void playlist_free(playlist_t *p)
{
	int i;
	for (i = 0; i < p->nseg; i++)
		free(p->seg[i]);
	free(p->seg);
	memset(p, 0, sizeof *p);
}

static void join_url(const char *base, const char *ref, char *out, size_t size)
{
	if (!strncmp(ref, "https://", 8)) {
		copy_text(out, size, ref, strlen(ref));
	} else if (ref[0] == '/') {
		const char *slash = strchr(base + 8, '/');
		size_t n = slash ? (size_t)(slash - base) : strlen(base);
		snprintf(out, size, "%.*s%s", (int)n, base, ref);
	} else {
		const char *q = strchr(base, '?'), *slash;
		size_t n = q ? (size_t)(q - base) : strlen(base);
		for (slash = base + n; slash > base && *slash != '/'; slash--)
			;
		snprintf(out, size, "%.*s/%s", (int)(slash - base), base, ref);
	}
}

static int load_playlist(conn_t *c, const char *url, playlist_t *pl)
{
	buf_t body = { 0 };
	int status = 0, rc = -1, cap = 0;
	char *line, *save = NULL;
	memset(pl, 0, sizeof *pl);
	if (fetch_url(c, url, &body, &status) || status != 200 || !body.data ||
	    strncmp((const char *)body.data, "#EXTM3U", 7)) {
		logf_("playlist: HTTP %d", status);
		goto out;
	}
	if (strstr((const char *)body.data, "#EXT-X-KEY") && !strstr((const char *)body.data, "METHOD=NONE")) {
		logf_("playlist: encrypted, not played");
		goto out;
	}
	for (line = strtok_r((char *)body.data, "\r\n", &save); line; line = strtok_r(NULL, "\r\n", &save)) {
		if (!strncmp(line, "#EXT-X-MAP:", 11)) {
			char *u = strstr(line, "URI=\""), *e;
			if (u && (e = strchr(u + 5, '"')) != NULL) {
				*e = 0;
				join_url(url, u + 5, pl->init, sizeof pl->init);
			}
		} else if (line[0] && line[0] != '#') {
			char full[2048];
			if (pl->nseg == cap) {
				int ncap = cap ? cap * 2 : 128;
				char **next = realloc(pl->seg, (size_t)ncap * sizeof *next);
				if (!next)
					goto out;
				pl->seg = next;
				cap = ncap;
			}
			join_url(url, line, full, sizeof full);
			pl->seg[pl->nseg] = strdup(full);
			if (!pl->seg[pl->nseg])
				goto out;
			pl->nseg++;
		}
	}
	rc = pl->init[0] && pl->nseg ? 0 : -1;
	if (rc)
		logf_("playlist: no init or no segments");
out:
	buf_free(&body);
	if (rc)
		playlist_free(pl);
	return rc;
}

/* how long a lost segment is waited for before each further try (seconds): the player holds sound in hand meanwhile,
   and this radio's Wi-Fi comes back within seconds more often than not */
static const int SEGMENT_WAITS[] = { 2, 2, 4, 4, 4 };
#define SEGMENT_TRIES ((int)(sizeof SEGMENT_WAITS / sizeof SEGMENT_WAITS[0]) + 1)

/* Serve one track's audio as ADTS AAC on fd: the playlist (its address already found by the helper, `first_url`), the
   init segment's configuration, then segment after segment. A refused segment address reads the playlist again once
   and goes on at the same segment; a segment that does not come is tried again with waits. A track that cannot be
   sent to its end is ended with a reset, not a clean close, so that the player reports a failed track (and the
   applet goes on to the next) instead of a finished one. */
static void serve_audio(int fd, long long id, const char *first_url)
{
	conn_t media = { 0 };
	playlist_t pl;
	aac_cfg_t cfg;
	buf_t seg = { 0 }, adts = { 0 };
	char url[4096];
	int status = 0, i, frames = 0, refreshed = 0, sent_head = 0, broken = 0;
	static const char head[] = "HTTP/1.0 200 OK\r\nContent-Type: audio/aac\r\nCache-Control: no-store\r\n"
				   "Connection: close\r\n\r\n";
	static const char fail[] = "HTTP/1.0 502 Bad Gateway\r\nContent-Length: 0\r\nConnection: close\r\n\r\n";
	copy_text(url, sizeof url, first_url, strlen(first_url));
	if (load_playlist(&media, url, &pl))
		goto failed;
	if (fetch_url(&media, pl.init, &seg, &status) || status != 200 || parse_init(seg.data, seg.len, &cfg)) {
		logf_("track %lld: init segment unusable (HTTP %d)", id, status);
		playlist_free(&pl);
		goto failed;
	}
	logf_("track %lld: %d segments, AAC profile %d, rate index %d, %d channel(s)", id, pl.nseg, cfg.profile,
	      cfg.sfi, cfg.channels);
	if (send_all_fd(fd, (const unsigned char *)head, sizeof head - 1))
		goto done;
	sent_head = 1;
	for (i = 0; i < pl.nseg; i++) {
		int tries, wait = 0;
		for (tries = 0; tries < SEGMENT_TRIES; tries++) {
			if (wait)
				sleep((unsigned)SEGMENT_WAITS[tries - 1]);
			wait = 1;
			seg.len = 0;
			status = 0;
			if (fetch_url(&media, pl.seg[i], &seg, &status) == 0 && status == 200)
				break;
			if ((status == 401 || status == 403 || status == 404 || status == 410) && !refreshed) {
				playlist_t fresh;
				memset(&fresh, 0, sizeof fresh);
				refreshed = 1;
				wait = 0;       /* a new address is tried at once */
				logf_("track %lld: segment %d refused (HTTP %d); reading the playlist again", id, i, status);
				if (stream_playlist(id, url, sizeof url) == 0 && load_playlist(&media, url, &fresh) == 0 &&
				    fresh.nseg == pl.nseg) {
					playlist_free(&pl);
					pl = fresh;
				} else if (fresh.nseg) {
					playlist_free(&fresh);
				}
			}
		}
		if (tries == SEGMENT_TRIES) {
			logf_("track %lld: segment %d of %d lost (HTTP %d); the track ends here", id, i, pl.nseg, status);
			broken = 1;
			break;
		}
		refreshed = 0;
		adts.len = 0;
		if (segment_to_adts(seg.data, seg.len, &cfg, &adts, &frames)) {
			logf_("track %lld: segment %d not understood; the track ends here", id, i);
			broken = 1;
			break;
		}
		if (send_all_fd(fd, adts.data, adts.len)) {
			logf_("track %lld: the player closed at segment %d of %d", id, i, pl.nseg);
			break;
		}
	}
	if (i == pl.nseg)
		logf_("track %lld: sent whole, %d frames", id, frames);
	playlist_free(&pl);
	goto done;
failed:
	if (!sent_head)
		send_all_fd(fd, (const unsigned char *)fail, sizeof fail - 1);
done:
	if (broken) {
		struct linger reset = { 1, 0 };
		setsockopt(fd, SOL_SOCKET, SO_LINGER, &reset, sizeof reset);
	}
	conn_close(&media);
	buf_free(&seg);
	buf_free(&adts);
}

/* ------------------------------------------------------------------------------------------------ the server */

static int g_port = 17893;
static int g_listener = -1;
static volatile pid_t audio_pid;     /* the process sending the track now playing; 0 once it has ended */

/* a track's process has ended: it is collected here, and its number forgotten, so that the number (which the
   system gives to another program in time) is never sent a signal after its process is gone */
static void on_child(int sig)
{
	int saved = errno;
	pid_t pid;
	(void)sig;
	while ((pid = waitpid(-1, NULL, WNOHANG)) > 0)
		if (pid == audio_pid)
			audio_pid = 0;
	errno = saved;
}

static int query_value(const char *target, const char *name, char *out, size_t size)
{
	const char *query = strchr(target, '?'), *p;
	size_t name_len = strlen(name);
	out[0] = 0;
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

static void send_reply(int fd, int status, const char *body)
{
	char headers[256];
	int n = snprintf(headers, sizeof headers, "HTTP/1.0 %d %s\r\nContent-Type: application/json; charset=utf-8\r\n"
			 "Content-Length: %u\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n", status,
			 status == 200 ? "OK" : status == 400 ? "Bad Request" : status == 404 ? "Not Found" : "Bad Gateway",
			 (unsigned)strlen(body));
	if (n > 0 && send_all_fd(fd, (const unsigned char *)headers, (size_t)n) == 0)
		send_all_fd(fd, (const unsigned char *)body, strlen(body));
}

static void track_json(buf_t *b, const track_t *t, const track_t *after)
{
	buf_printf(b, "{\"url\":\"http://127.0.0.1:%d/audio?id=%lld\",\"tid\":\"%lld\",\"title\":", g_port, t->id, t->id);
	buf_json_string(b, t->title);
	buf_puts(b, ",\"artist\":");
	buf_json_string(b, t->artist);
	buf_puts(b, ",\"genre\":");
	buf_json_string(b, t->genre);
	buf_puts(b, ",\"art\":");
	buf_json_string(b, t->art);
	buf_puts(b, ",\"nextart\":");
	buf_json_string(b, after && after->ok ? after->art : "");
	buf_printf(b, ",\"tlen\":%lld}", t->ms / 1000);
}

static void serve_client(int fd)
{
	char req[4096], target[3000], value[1200];
	size_t have = 0;
	buf_t reply = { 0 };
	for (;;) {
		ssize_t rc = recv(fd, req + have, sizeof req - 1 - have, 0);
		if (rc < 0 && errno == EINTR)
			continue;
		if (rc <= 0)
			return;
		have += (size_t)rc;
		req[have] = 0;
		if (strstr(req, "\r\n\r\n") || have == sizeof req - 1)
			break;
	}
	if (sscanf(req, "GET %2999s", target) != 1) {
		send_reply(fd, 400, "{\"error\":\"GET only\"}");
		return;
	}
	if (!strncmp(target, "/audio?", 7)) {
		static char stream[4096];
		long long id;
		pid_t pid;
		sigset_t child, before;
		query_value(target, "id", value, sizeof value);
		id = atoll(value);
		if (id <= 0) {
			send_reply(fd, 400, "{\"error\":\"no id\"}");
			return;
		}
		sigemptyset(&child);
		sigaddset(&child, SIGCHLD);
		/* one track's sound at a time: a new one ends the one before (while it still runs) */
		sigprocmask(SIG_BLOCK, &child, &before);
		if (audio_pid > 0)
			kill(audio_pid, SIGTERM);
		audio_pid = 0;
		sigprocmask(SIG_SETMASK, &before, NULL);
		/* the stream's address is found here, on the connection the helper keeps to SoundCloud: the track's own
		   process would need a new one (about a second of this radio's processor) */
		if (stream_playlist(id, stream, sizeof stream)) {
			send_reply(fd, 502, "{\"error\":\"no stream\"}");
			return;
		}
		sigprocmask(SIG_BLOCK, &child, &before);
		pid = fork();
		if (pid == 0) {
			signal(SIGCHLD, SIG_DFL);
			sigprocmask(SIG_SETMASK, &before, NULL);
			if (g_listener >= 0)
				close(g_listener);      /* (a helper started again must be able to listen while this track plays) */
			conn_forget(&api_conn);
			mbedtls_ctr_drbg_reseed(&drbg, (const unsigned char *)&id, sizeof id);
			serve_audio(fd, id, stream);
			close(fd);
			_exit(0);
		}
		if (pid > 0)
			audio_pid = pid;
		sigprocmask(SIG_SETMASK, &before, NULL);
		if (pid < 0)
			send_reply(fd, 502, "{\"error\":\"no process\"}");
		return;
	}
	if (!strcmp(target, "/health")) {
		snprintf(value, sizeof value, "{\"ok\":true,\"version\":\"%s\",\"quality\":%d}", VERSION, g_quality);
		send_reply(fd, 200, value);
		return;
	}
	if (!strncmp(target, "/quality?", 9)) {
		query_value(target, "kbps", value, sizeof value);
		g_quality = atoi(value) == 96 ? 96 : 160;
		snprintf(value, sizeof value, "{\"quality\":%d}", g_quality);
		send_reply(fd, 200, value);
		return;
	}
	if (!strcmp(target, "/home")) {
		if (load_home(&reply) == 0 && reply.data)
			send_reply(fd, 200, (const char *)reply.data);
		else
			send_reply(fd, 502, "{\"error\":\"SoundCloud did not answer\"}");
		buf_free(&reply);
		return;
	}
	if (!strncmp(target, "/list?", 6)) {
		list_t l;
		query_value(target, "sid", value, sizeof value);
		if (load_list(value, &l) == 0) {
			list_json(&l, &reply);
			send_reply(fd, 200, (const char *)reply.data);
		} else {
			send_reply(fd, 502, "{\"error\":\"SoundCloud did not answer\"}");
		}
		list_free(&l);
		buf_free(&reply);
		return;
	}
	if (!strncmp(target, "/next?", 6)) {
		track_t t, after;
		char last[64];
		query_value(target, "sid", value, sizeof value);
		query_value(target, "last", last, sizeof last);
		if (!value[0]) {
			send_reply(fd, 400, "{\"error\":\"no sid\"}");
			return;
		}
		if (next_track(value, atoll(last), &t, &after) == 0) {
			track_json(&reply, &t, &after);
			send_reply(fd, 200, (const char *)reply.data);
		} else {
			send_reply(fd, 502, "{\"error\":\"no track\"}");
		}
		buf_free(&reply);
		return;
	}
	send_reply(fd, 404, "{\"error\":\"unknown\"}");
}

static int run_server(const char *ca_file, const char *pid_file)
{
	int listener, one = 1;
	struct sockaddr_in addr;
	struct sigaction child;
	if (tls_setup(ca_file)) {
		logf_("TLS setup failed");
		return 2;
	}
	memset(&child, 0, sizeof child);
	child.sa_handler = on_child;
	child.sa_flags = SA_RESTART | SA_NOCLDSTOP;
	sigemptyset(&child.sa_mask);
	sigaction(SIGCHLD, &child, NULL);
	signal(SIGPIPE, SIG_IGN);
	id_load();
	listener = socket(AF_INET, SOCK_STREAM, 0);
	if (listener < 0)
		return 2;
	setsockopt(listener, SOL_SOCKET, SO_REUSEADDR, &one, sizeof one);
	memset(&addr, 0, sizeof addr);
	addr.sin_family = AF_INET;
	addr.sin_port = htons((unsigned short)g_port);
	addr.sin_addr.s_addr = htonl(0x7F000001);
	if (bind(listener, (struct sockaddr *)&addr, sizeof addr) || listen(listener, 8)) {
		logf_("cannot listen on 127.0.0.1:%d", g_port);
		return 2;
	}
	fcntl(listener, F_SETFD, FD_CLOEXEC);
	g_listener = listener;
	/* the helper's own number, written only once it listens: a second start that finds the port taken ends without
	   touching it (the applet looks for the helper by this file, not by name, which a track's process also bears) */
	if (pid_file) {
		FILE *f = fopen(pid_file, "w");
		if (f) {
			fprintf(f, "%ld\n", (long)getpid());
			fclose(f);
		}
	}
	logf_("screlay %s listening on 127.0.0.1:%d; the web id and stream addresses are not logged", VERSION, g_port);
	for (;;) {
		int fd = accept(listener, NULL, NULL);
		struct timeval tv = { 20, 0 };
		if (fd < 0) {
			if (errno != EINTR)
				usleep(100000);
			continue;
		}
		setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof tv);
		serve_client(fd);
		close(fd);
	}
}

/* ------------------------------------------------------------------------------------------------ tests */

static int selftest(void)
{
	static const char *json = "{\"a\":[1,{\"kind\":\"track\",\"t\":\"x\\u00e9\\\"y\"}],\"b\":{\"c\":true,\"d\":null}}";
	/* a hand-made init (esds: AAC LC, 44100, stereo; trex default size 0) and one segment with two samples */
	static const unsigned char esds_box[] = {
		0, 0, 0, 39, 'e', 's', 'd', 's', 0, 0, 0, 0,
		0x03, 25, 0, 1, 0,
		0x04, 17, 0x40, 0x15, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
		0x05, 2, 0x12, 0x10,
		0x06, 1, 2
	};
	unsigned char seg[200];
	size_t n = 0;
	jdoc_t d;
	char text[64];
	aac_cfg_t cfg;
	buf_t out = { 0 };
	int frames = 0, json_ok, init_ok, seg_ok, url_ok;
	json_ok = jparse(&d, json, strlen(json)) == 0 &&
		  jnum(&d, d.n[jget(&d, 0, "a")].child) == 1 &&
		  !strcmp(jstr(&d, jget(&d, d.n[d.n[jget(&d, 0, "a")].child].next, "t"), text, sizeof text), "x\xc3\xa9\"y") &&
		  !strcmp(jstr(&d, jpath(&d, 0, "b.c"), text, sizeof text), "true") &&
		  !strcmp(jstr(&d, jpath(&d, 0, "b.d"), text, sizeof text), "");
	jfree(&d);
	init_ok = parse_init(esds_box, sizeof esds_box, &cfg) == 0 && cfg.profile == 1 && cfg.sfi == 4 && cfg.channels == 2;
	/* moof(76) { mfhd(16), traf(52) { tfhd(16, flags 0x020000), trun(28, flags 0x201: data offset, sizes 3 and 2) } }
	   then mdat(13); the samples start at moof + 84 */
#define PUT32(v) do { unsigned v_ = (unsigned)(v); seg[n++] = (unsigned char)(v_ >> 24); \
	seg[n++] = (unsigned char)(v_ >> 16); seg[n++] = (unsigned char)(v_ >> 8); seg[n++] = (unsigned char)v_; } while (0)
#define PUTS(s) do { memcpy(seg + n, s, 4); n += 4; } while (0)
	PUT32(76); PUTS("moof");
	PUT32(16); PUTS("mfhd"); PUT32(0); PUT32(1);
	PUT32(52); PUTS("traf");
	PUT32(16); PUTS("tfhd"); PUT32(0x020000); PUT32(1);
	PUT32(28); PUTS("trun"); PUT32(0x000201); PUT32(2); PUT32(84); PUT32(3); PUT32(2);
	PUT32(13); PUTS("mdat");
	seg[n++] = 0xA1; seg[n++] = 0xA2; seg[n++] = 0xA3; seg[n++] = 0xB1; seg[n++] = 0xB2;
#undef PUT32
#undef PUTS
	seg_ok = segment_to_adts(seg, n, &cfg, &out, &frames) == 0 && frames == 2 && out.len == 7 + 3 + 7 + 2 &&
		 out.data[0] == 0xFF && out.data[1] == 0xF1 && out.data[7] == 0xA1 && out.data[17] == 0xB1 &&
		 (((out.data[3] & 3) << 11) | (out.data[4] << 3) | (out.data[5] >> 5)) == 10;
	buf_free(&out);
	{
		char joined[256];
		join_url("https://h.example/a/b/playlist.m3u8?x=1", "data000.m4s", joined, sizeof joined);
		url_ok = !strcmp(joined, "https://h.example/a/b/data000.m4s");
		join_url("https://h.example/a/b/playlist.m3u8", "/c/d.m4s", joined, sizeof joined);
		url_ok = url_ok && !strcmp(joined, "https://h.example/c/d.m4s");
	}
	{
		const char *with = "q:t:a@b@123", *without = "q:t:a@b", *plain = "pl:5@77";
		int mark_ok = start_mark(with) == with + 7 && start_mark(without) == NULL && start_mark(plain) == plain + 4 &&
			      start_mark("pl:5@") == NULL;
		int bound_ok;
		/* the same segment with its data offset pointing before the segment must be refused, not read */
		seg[64] = 0xFF; seg[65] = 0xFF; seg[66] = 0xFF; seg[67] = 0x00;
		frames = 0;
		bound_ok = segment_to_adts(seg, n, &cfg, &out, &frames) == -1 && frames == 0;
		buf_free(&out);
		printf("selftest: json=%d init=%d segment=%d url=%d mark=%d bound=%d\n", json_ok, init_ok, seg_ok, url_ok,
		       mark_ok, bound_ok);
		url_ok = url_ok && mark_ok && bound_ok;
	}
	printf("selftest: %s\n", json_ok && init_ok && seg_ok && url_ok ? "PASS" : "FAIL");
	return json_ok && init_ok && seg_ok && url_ok ? 0 : 1;
}

int main(int argc, char **argv)
{
	const char *ca = NULL, *pid_file = NULL;
	int serve = 0, i;
	setvbuf(stdout, NULL, _IOLBF, 0);
	for (i = 1; i < argc; i++) {
		if (!strcmp(argv[i], "--serve"))
			serve = 1;
		else if (!strcmp(argv[i], "--ca") && i + 1 < argc)
			ca = argv[++i];
		else if (!strcmp(argv[i], "--port") && i + 1 < argc)
			g_port = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--pidfile") && i + 1 < argc)
			pid_file = argv[++i];
		else if (!strcmp(argv[i], "--state") && i + 1 < argc) {
			i++;
			copy_text(g_state_dir, sizeof g_state_dir, argv[i], strlen(argv[i]));
		} else if (!strcmp(argv[i], "--quality") && i + 1 < argc)
			g_quality = atoi(argv[++i]) == 96 ? 96 : 160;
		else if (!strcmp(argv[i], "--selftest"))
			return selftest();
		else {
			fprintf(stderr, "unknown or incomplete argument\n");
			return 2;
		}
	}
	if (serve && ca)
		return run_server(ca, pid_file);
	fprintf(stderr, "usage: screlay --serve --ca <cacert.pem> [--port 17893] [--state <folder>] [--quality 160|96]\n"
			"               [--pidfile <file>]\n"
			"       screlay --selftest\n");
	return 2;
}
