/* bcrelay.c - native Bandcamp helper for the radio: reads Bandcamp's public interfaces with no account (the website's
   Discover and search, the Android app's album and artist details, Bandcamp Weekly), serves the applet small lists on
   127.0.0.1, picks the next track of an album or a list of albums, and hands the player each track's MP3 address */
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
#define BC_HOST "bandcamp.com"
#define AGENT "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/142.0.0.0 Safari/537.36"
#define ORIGIN "https://bandcamp.com"
#define BODY_MAX (2u << 20)   /* the largest reply read */
#define MAX_ALBUMS 60         /* the albums of a list kept for play */
#define MAX_TRACKS 120        /* the tracks of an album kept */
#define SHOW_MAX 100          /* the rows of a list shown */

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
	rc = mbedtls_ctr_drbg_seed(&drbg, mbedtls_entropy_func, &entropy, (const unsigned char *)"bcrelay", 7);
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

/* one request (GET, HEAD, or POST with a JSON body) on the connection; -2: the kept connection failed before any reply
   (worth one new connection) */
static int conn_request(conn_t *c, const char *method, const char *host, const char *path, const char *json_body,
			buf_t *out, int *status, char *location, size_t locsize)
{
	int head_only = !strcmp(method, "HEAD");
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
	buf_printf(&request, "%s %s HTTP/1.1\r\nHost: %s\r\nUser-Agent: %s\r\nAccept: */*\r\n"
		   "Accept-Encoding: identity\r\nOrigin: " ORIGIN "\r\nReferer: " ORIGIN "/\r\n"
		   "Connection: keep-alive\r\n", method, path, host, AGENT);
	if (json_body)
		buf_printf(&request, "Content-Type: application/json\r\nContent-Length: %u\r\n", (unsigned)strlen(json_body));
	buf_puts(&request, "\r\n");
	if (json_body)
		buf_puts(&request, json_body);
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
	if (head_only) {            /* a HEAD's reply has no body, whatever its length says */
		left = 0;
		chunked = 0;
	} else if (left < 0 && !chunked) {
		server_close = 1;
	}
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
			rc = conn_request(c, "GET", host, path, NULL, out, status, location, sizeof location);
		} else {
			rc = conn_request(c, "GET", host, path, NULL, out, status, location, sizeof location);
			if (rc == -2) {         /* the kept connection had been closed by the server: once more, new */
				out->len = 0;
				if (conn_open(c, host))
					return -1;
				rc = conn_request(c, "GET", host, path, NULL, out, status, location, sizeof location);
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

/* POST a JSON body to an https address on the given connection (no redirects followed) */
static int post_url(conn_t *c, const char *url, const char *json_body, buf_t *out, int *status)
{
	char host[128];
	const char *path;
	int rc;
	if (split_url(url, host, sizeof host, &path))
		return -1;
	out->len = 0;
	if (!c->open || strcmp(c->host, host)) {
		if (conn_open(c, host))
			return -1;
		return conn_request(c, "POST", host, path, json_body, out, status, NULL, 0) ? -1 : 0;
	}
	rc = conn_request(c, "POST", host, path, json_body, out, status, NULL, 0);
	if (rc == -2) {
		out->len = 0;
		if (conn_open(c, host))
			return -1;
		rc = conn_request(c, "POST", host, path, json_body, out, status, NULL, 0);
	}
	return rc ? -1 : 0;
}

/* ------------------------------------------------------------------------------------------------ Bandcamp calls */

static conn_t bc_conn;               /* kept open to bandcamp.com between the applet's requests */
static int g_port = 17894;

static int log_status(const char *what, const char *path, int status)
{
	char shown[120];
	copy_text(shown, sizeof shown, path, strcspn(path, "?"));
	logf_("%s %s: HTTP %d", what, shown, status);
	return -1;
}

static int bc_json(const char *method, const char *path, const char *body, buf_t *reply, jdoc_t *doc)
{
	int status = 0, rc;
	char url[2048];
	snprintf(url, sizeof url, "https://" BC_HOST "%s", path);
	if (!strcmp(method, "POST"))
		rc = post_url(&bc_conn, url, body, reply, &status);
	else
		rc = fetch_url(&bc_conn, url, reply, &status);
	if (rc || status != 200 || !reply->data)
		return log_status(method, path, status);
	if (jparse(doc, (const char *)reply->data, reply->len)) {
		logf_("%s: reply not JSON", path);
		jfree(doc);
		return -1;
	}
	if (jget(doc, 0, "error") >= 0 || jget(doc, 0, "__api_special__") >= 0) {
		logf_("%s: refused", path);
		jfree(doc);
		return -1;
	}
	return 0;
}

/* a picture's address at the size Now Playing shows (Small Art draws 143 pixels: Bandcamp's size 7, 160 pixels) */
static void art_url(long long art_id, int album_art, char *out, size_t size)
{
	if (art_id > 0)
		snprintf(out, size, "https://f4.bcbits.com/img/%s%010lld_7.jpg", album_art ? "a" : "", art_id);
	else
		out[0] = 0;
}

/* ------------------------------------------------------------------------------------------------ lists */

/* What a list id names ("sid"):
     disc:<slice>:<genre>      Discover: best-selling (top), new arrivals (new) or random (rand); genre "" for all
     al:<band>:<id>:<a|t>      an album's (or a single track's) tracks
     band:<band id>            an artist's releases
     q:<b|a|t>:<text>          a search for artists, albums, tracks
     weekly                    the latest Bandcamp Weekly shows
     wk:<show id>              one show (only for playing)
   A list played from a chosen album or track adds "@<album sid>" or "@<track id>". */

typedef struct {
	int kind;          /* 'a' album, 't' track of an album, 's' a song to play at once, 'u' artist, 'w' show */
	char id[200], title[256], sub[256];
	long long secs;
} row_t;

typedef struct {
	row_t *rows;
	int count, cap;
	char title[256];
} list_t;

static void list_free(list_t *l)
{
	free(l->rows);
	memset(l, 0, sizeof *l);
}

static row_t *list_row(list_t *l, int kind)
{
	if (l->count >= SHOW_MAX)
		return NULL;
	if (l->count == l->cap) {
		int cap = l->cap ? l->cap * 2 : 32;
		row_t *r = realloc(l->rows, (size_t)cap * sizeof *r);
		if (!r)
			return NULL;
		l->rows = r;
		l->cap = cap;
	}
	memset(&l->rows[l->count], 0, sizeof l->rows[0]);
	l->rows[l->count].kind = kind;
	return &l->rows[l->count++];
}

typedef struct {
	long long id, art_id;
	char title[256], artist[192], album[256], stream[1024];
	double secs;
} track_t;

typedef struct {
	char sid[200], title[256], artist[192];
	long long art_id;
	track_t *tracks;
	int count;
} album_t;

static void album_free(album_t *a)
{
	free(a->tracks);
	memset(a, 0, sizeof *a);
}

/* an album (or a single track) through the Android app's interface; only the tracks that stream are kept */
static int load_album(const char *sid, album_t *out)
{
	long long band = 0, id = 0;
	char type = 'a', path[160];
	buf_t body = { 0 };
	jdoc_t d;
	int arr, x;
	memset(out, 0, sizeof *out);
	if (sscanf(sid, "al:%lld:%lld:%c", &band, &id, &type) != 3 || band <= 0 || id <= 0)
		return -1;
	snprintf(path, sizeof path, "/api/mobile/24/tralbum_details?band_id=%lld&tralbum_type=%c&tralbum_id=%lld", band,
		 type == 't' ? 't' : 'a', id);
	if (bc_json("GET", path, NULL, &body, &d)) {
		buf_free(&body);
		return -1;
	}
	copy_text(out->sid, sizeof out->sid, sid, strcspn(sid, "@"));
	jstr(&d, jget(&d, 0, "title"), out->title, sizeof out->title);
	jstr(&d, jget(&d, 0, "tralbum_artist"), out->artist, sizeof out->artist);
	if (!out->artist[0])
		jstr(&d, jpath(&d, 0, "band.name"), out->artist, sizeof out->artist);
	out->art_id = jnum(&d, jget(&d, 0, "art_id"));
	arr = jget(&d, 0, "tracks");
	out->tracks = calloc(MAX_TRACKS, sizeof *out->tracks);
	if (!out->tracks) {
		jfree(&d);
		buf_free(&body);
		return -1;
	}
	for (x = arr >= 0 ? d.n[arr].child : -1; x >= 0 && out->count < MAX_TRACKS; x = d.n[x].next) {
		track_t *t = &out->tracks[out->count];
		char text[16];
		memset(t, 0, sizeof *t);
		jstr(&d, jpath(&d, x, "streaming_url.mp3-128"), t->stream, sizeof t->stream);
		if (strncmp(t->stream, "https://", 8) && strncmp(t->stream, "http://", 7))
			continue;
		if (!strcmp(jstr(&d, jget(&d, x, "is_streamable"), text, sizeof text), "false"))
			continue;
		t->id = jnum(&d, jget(&d, x, "track_id"));
		jstr(&d, jget(&d, x, "title"), t->title, sizeof t->title);
		jstr(&d, jget(&d, x, "band_name"), t->artist, sizeof t->artist);
		if (!t->artist[0])
			copy_text(t->artist, sizeof t->artist, out->artist, strlen(out->artist));
		copy_text(t->album, sizeof t->album, out->title, strlen(out->title));
		t->art_id = jnum(&d, jget(&d, x, "art_id"));
		if (t->art_id <= 0)
			t->art_id = out->art_id;
		t->secs = atof(jstr(&d, jget(&d, x, "duration"), text, sizeof text));
		if (t->id > 0 && t->title[0])
			out->count++;
	}
	jfree(&d);
	buf_free(&body);
	return 0;
}

/* Discover's albums (and tracks), as the website asks: the slice and the genre */
static int discover(const char *slice, const char *genre, int size, list_t *l)
{
	buf_t body = { 0 }, post = { 0 };
	jdoc_t d;
	int arr, x;
	buf_printf(&post, "{\"tag_norm_names\":[");
	if (genre[0])
		buf_json_string(&post, genre);
	buf_printf(&post, "],\"slice\":");
	buf_json_string(&post, slice);
	buf_printf(&post, ",\"size\":%d,\"include_result_types\":[\"a\",\"s\"],\"category_id\":0,\"geoname_id\":0,"
		   "\"cursor\":\"*\"}", size);
	if (bc_json("POST", "/api/discover/1/discover_web", (const char *)post.data, &body, &d)) {
		buf_free(&body);
		buf_free(&post);
		return -1;
	}
	arr = jget(&d, 0, "results");
	for (x = arr >= 0 ? d.n[arr].child : -1; x >= 0; x = d.n[x].next) {
		char type[8], stream[16], disabled[8];
		row_t *r;
		jstr(&d, jget(&d, x, "itemType"), type, sizeof type);
		jstr(&d, jpath(&d, x, "playerData.streamUrl"), stream, sizeof stream);
		jstr(&d, jpath(&d, x, "playerData.isStreamingDisabled"), disabled, sizeof disabled);
		if ((type[0] != 'a' && type[0] != 't') || !stream[0] || !strcmp(disabled, "true"))
			continue;
		r = list_row(l, 'a');
		if (!r)
			break;
		snprintf(r->id, sizeof r->id, "al:%lld:%lld:%c", jnum(&d, jget(&d, x, "bandId")), jnum(&d, jget(&d, x, "itemId")),
			 type[0]);
		jstr(&d, jget(&d, x, "title"), r->title, sizeof r->title);
		jstr(&d, jget(&d, x, "albumArtist"), r->sub, sizeof r->sub);
		if (!r->sub[0])
			jstr(&d, jget(&d, x, "bandName"), r->sub, sizeof r->sub);
		r->secs = (long long)atof(jstr(&d, jget(&d, x, "duration"), stream, sizeof stream));
	}
	jfree(&d);
	buf_free(&body);
	buf_free(&post);
	return 0;
}

static int artist_releases(long long band, list_t *l)
{
	buf_t body = { 0 };
	jdoc_t d;
	char path[96];
	int arr, x;
	snprintf(path, sizeof path, "/api/mobile/24/band_details?band_id=%lld", band);
	if (bc_json("GET", path, NULL, &body, &d)) {
		buf_free(&body);
		return -1;
	}
	jstr(&d, jget(&d, 0, "name"), l->title, sizeof l->title);
	arr = jget(&d, 0, "discography");
	for (x = arr >= 0 ? d.n[arr].child : -1; x >= 0; x = d.n[x].next) {
		char type[16];
		row_t *r;
		jstr(&d, jget(&d, x, "item_type"), type, sizeof type);
		if (strcmp(type, "album") && strcmp(type, "track"))
			continue;
		r = list_row(l, 'a');
		if (!r)
			break;
		snprintf(r->id, sizeof r->id, "al:%lld:%lld:%c", jnum(&d, jget(&d, x, "band_id")), jnum(&d, jget(&d, x, "item_id")),
			 type[0]);
		jstr(&d, jget(&d, x, "title"), r->title, sizeof r->title);
		jstr(&d, jget(&d, x, "artist_name"), r->sub, sizeof r->sub);
		if (!r->sub[0])
			jstr(&d, jget(&d, x, "band_name"), r->sub, sizeof r->sub);
	}
	jfree(&d);
	buf_free(&body);
	return 0;
}

/* Bandcamp's own search (its search box's suggestions): artists, albums or tracks */
static int search(char what, const char *text, list_t *l)
{
	buf_t body = { 0 }, post = { 0 };
	jdoc_t d;
	char filter[2] = { what, 0 };
	int arr, x;
	buf_puts(&post, "{\"search_text\":");
	buf_json_string(&post, text);
	buf_puts(&post, ",\"search_filter\":");
	buf_json_string(&post, filter);
	buf_puts(&post, ",\"full_page\":true,\"fan_id\":null}");
	if (bc_json("POST", "/api/bcsearch_public_api/1/autocomplete_elastic", (const char *)post.data, &body, &d)) {
		buf_free(&body);
		buf_free(&post);
		return -1;
	}
	arr = jpath(&d, 0, "auto.results");
	for (x = arr >= 0 ? d.n[arr].child : -1; x >= 0; x = d.n[x].next) {
		char type[8];
		long long id = jnum(&d, jget(&d, x, "id")), band = jnum(&d, jget(&d, x, "band_id"));
		row_t *r;
		jstr(&d, jget(&d, x, "type"), type, sizeof type);
		if (type[0] != what || id <= 0)
			continue;
		if (what == 'b') {
			r = list_row(l, 'u');
			if (!r)
				break;
			snprintf(r->id, sizeof r->id, "band:%lld", id);
			jstr(&d, jget(&d, x, "location"), r->sub, sizeof r->sub);
			if (!r->sub[0])
				jstr(&d, jget(&d, x, "genre_name"), r->sub, sizeof r->sub);
		} else if (what == 'a') {
			if (band <= 0)
				continue;
			r = list_row(l, 'a');
			if (!r)
				break;
			snprintf(r->id, sizeof r->id, "al:%lld:%lld:a", band, id);
			jstr(&d, jget(&d, x, "band_name"), r->sub, sizeof r->sub);
		} else {
			long long album = jnum(&d, jget(&d, x, "album_id"));
			if (band <= 0)
				continue;
			r = list_row(l, 's');
			if (!r)
				break;
			/* a track found is played from its album (from that track on), or alone when it has no album */
			if (album > 0)
				snprintf(r->id, sizeof r->id, "al:%lld:%lld:a@%lld", band, album, id);
			else
				snprintf(r->id, sizeof r->id, "al:%lld:%lld:t", band, id);
			jstr(&d, jget(&d, x, "band_name"), r->sub, sizeof r->sub);
		}
		jstr(&d, jget(&d, x, "name"), r->title, sizeof r->title);
	}
	jfree(&d);
	buf_free(&body);
	buf_free(&post);
	return 0;
}

static int weekly_list(list_t *l)
{
	buf_t body = { 0 };
	jdoc_t d;
	int arr, x;
	if (bc_json("GET", "/api/bcweekly/3/list?limit=12", NULL, &body, &d)) {
		buf_free(&body);
		return -1;
	}
	arr = jget(&d, 0, "results");
	for (x = arr >= 0 ? d.n[arr].child : -1; x >= 0; x = d.n[x].next) {
		char date[64];
		row_t *r = list_row(l, 'w');
		if (!r)
			break;
		snprintf(r->id, sizeof r->id, "wk:%lld", jnum(&d, jget(&d, x, "id")));
		jstr(&d, jget(&d, x, "title"), r->title, sizeof r->title);
		jstr(&d, jget(&d, x, "date"), date, sizeof date);
		copy_text(r->sub, sizeof r->sub, date, strlen(date) > 11 ? 11 : strlen(date));      /* "04 Dec 2026" */
	}
	jfree(&d);
	buf_free(&body);
	return 0;
}

/* The albums of the list of albums last loaded (Discover, an artist), kept half an hour: playing a list plays the
   list that was shown. Surprise me comes back different at every asking, so a second asking at play time played
   other albums than the ones on the screen. */
static struct {
	char sid[220];
	char albums[MAX_ALBUMS][200];
	int n;
	time_t at;
} shown;

static int load_list_once(const char *sid, list_t *l);

static int load_list(const char *sid, list_t *l)
{
	int rc = load_list_once(sid, l), i;
	if (!rc && (!strncmp(sid, "disc:", 5) || !strncmp(sid, "band:", 5)) && strlen(sid) < sizeof shown.sid) {
		copy_text(shown.sid, sizeof shown.sid, sid, strlen(sid));
		shown.n = 0;
		shown.at = time(NULL);
		for (i = 0; i < l->count && shown.n < MAX_ALBUMS; i++)
			if (!strncmp(l->rows[i].id, "al:", 3))
				copy_text(shown.albums[shown.n++], sizeof shown.albums[0], l->rows[i].id,
					  strcspn(l->rows[i].id, "@"));
	}
	return rc;
}

static int load_list_once(const char *sid, list_t *l)
{
	memset(l, 0, sizeof *l);
	if (!strncmp(sid, "disc:", 5)) {
		char slice[16];
		const char *genre = strchr(sid + 5, ':');
		if (!genre)
			return -1;
		copy_text(slice, sizeof slice, sid + 5, (size_t)(genre - sid - 5));
		return discover(slice, genre + 1, 40, l);
	}
	if (!strncmp(sid, "al:", 3)) {
		album_t a;
		int i;
		if (load_album(sid, &a))
			return -1;
		copy_text(l->title, sizeof l->title, a.title, strlen(a.title));
		for (i = 0; i < a.count; i++) {
			row_t *r = list_row(l, 't');
			if (!r)
				break;
			snprintf(r->id, sizeof r->id, "%lld", a.tracks[i].id);
			copy_text(r->title, sizeof r->title, a.tracks[i].title, strlen(a.tracks[i].title));
			copy_text(r->sub, sizeof r->sub, a.tracks[i].artist, strlen(a.tracks[i].artist));
			r->secs = (long long)a.tracks[i].secs;
		}
		album_free(&a);
		return 0;
	}
	if (!strncmp(sid, "band:", 5))
		return artist_releases(atoll(sid + 5), l);
	if (!strncmp(sid, "q:", 2) && strlen(sid) > 4 && sid[3] == ':' && strchr("bat", sid[2]))
		return search(sid[2], sid + 4, l);
	if (!strcmp(sid, "weekly"))
		return weekly_list(l);
	return -1;
}

static void list_json(const list_t *l, buf_t *reply)
{
	int i;
	buf_puts(reply, "{\"title\":");
	buf_json_string(reply, l->title);
	buf_puts(reply, ",\"items\":[");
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
		buf_printf(reply, ",\"d\":%lld}", r->secs);
	}
	buf_puts(reply, "]}");
}

/* ------------------------------------------------------------------------------------------------ play order */

/* What is being played: a list of albums (Discover, an artist) or one album, the album in hand and the place in it;
   or one Bandcamp Weekly show. */
static struct {
	char sid[220];
	char albums[MAX_ALBUMS][200];
	int nalbums, ai;
	album_t album;
	int ti;
} play;

/* the address the player is given: Bandcamp's stream address answers with a redirect to the file on its network;
   the redirect is followed here (on the kept connection) so that the player opens the file at once */
static void resolve_stream(const char *stream, char *out, size_t size)
{
	char host[128], location[2048] = "";
	const char *path;
	buf_t body = { 0 };
	int status = 0, rc;
	copy_text(out, size, stream, strlen(stream));
	if (!strncmp(stream, "http://", 7)) {
		snprintf(out, size, "https://%s", stream + 7);
	}
	if (split_url(out, host, sizeof host, &path) || strcmp(host, BC_HOST))
		return;
	if (!bc_conn.open || strcmp(bc_conn.host, host)) {
		if (conn_open(&bc_conn, host))
			return;
	}
	rc = conn_request(&bc_conn, "HEAD", host, path, NULL, &body, &status, location, sizeof location);
	if (rc == -2 && conn_open(&bc_conn, host) == 0)
		rc = conn_request(&bc_conn, "HEAD", host, path, NULL, &body, &status, location, sizeof location);
	if (rc == 0 && status >= 300 && status < 400 && !strncmp(location, "https://", 8))
		copy_text(out, size, location, strlen(location));
	buf_free(&body);
}

static int open_album_at(int ai, long long start_track)
{
	int i;
	album_free(&play.album);
	play.ti = 0;
	for (; ai < play.nalbums; ai++) {
		if (load_album(play.albums[ai], &play.album) == 0 && play.album.count) {
			play.ai = ai;
			if (start_track)
				for (i = 0; i < play.album.count; i++)
					if (play.album.tracks[i].id == start_track)
						play.ti = i;
			return 0;
		}
		album_free(&play.album);
		start_track = 0;
	}
	return -1;
}

static void track_reply(buf_t *b, const track_t *t, const track_t *after, const char *sid)
{
	char url[2048], art[160], nextart[160];
	resolve_stream(t->stream, url, sizeof url);
	art_url(t->art_id, 1, art, sizeof art);
	art_url(after ? after->art_id : 0, 1, nextart, sizeof nextart);
	buf_puts(b, "{\"url\":");
	buf_json_string(b, url);
	buf_printf(b, ",\"tid\":\"%lld\",\"title\":", t->id);
	buf_json_string(b, t->title);
	buf_puts(b, ",\"artist\":");
	buf_json_string(b, t->artist);
	buf_puts(b, ",\"album\":");
	buf_json_string(b, t->album);
	buf_puts(b, ",\"art\":");
	buf_json_string(b, art);
	buf_puts(b, ",\"nextart\":");
	buf_json_string(b, nextart);
	buf_puts(b, ",\"from\":");
	buf_json_string(b, sid);
	buf_printf(b, ",\"tlen\":%lld}", (long long)t->secs);
}

/* one Bandcamp Weekly show: its single MP3 and, for the titles, its tracks with their times */
static int weekly_show(long long id, buf_t *reply)
{
	buf_t body = { 0 };
	jdoc_t d;
	char path[80], stream[1024], url[2048], title[256], sub[256];
	int arr, x, n = 0;
	snprintf(path, sizeof path, "/api/bcweekly/3/get?id=%lld", id);
	if (bc_json("GET", path, NULL, &body, &d)) {
		buf_free(&body);
		return -1;
	}
	jstr(&d, jpath(&d, 0, "audio_stream.mp3-128"), stream, sizeof stream);
	if (strncmp(stream, "http", 4)) {
		jfree(&d);
		buf_free(&body);
		logf_("show %lld: no MP3", id);
		return -1;
	}
	resolve_stream(stream, url, sizeof url);
	jstr(&d, jget(&d, 0, "title"), title, sizeof title);
	jstr(&d, jget(&d, 0, "subtitle"), sub, sizeof sub);
	buf_puts(reply, "{\"url\":");
	buf_json_string(reply, url);
	buf_printf(reply, ",\"tid\":\"wk%lld\",\"title\":", id);
	buf_json_string(reply, title);
	buf_puts(reply, ",\"artist\":\"Bandcamp Weekly\",\"album\":");
	buf_json_string(reply, sub);
	buf_puts(reply, ",\"art\":\"\",\"nextart\":\"\"");
	buf_printf(reply, ",\"tlen\":%lld,\"marks\":[", (long long)atof(jstr(&d, jget(&d, 0, "audio_duration"), path, sizeof path)));
	arr = jget(&d, 0, "tracks");
	for (x = arr >= 0 ? d.n[arr].child : -1; x >= 0 && n < 60; x = d.n[x].next) {
		char t[256], a[192], art[160];
		jstr(&d, jget(&d, x, "title"), t, sizeof t);
		jstr(&d, jget(&d, x, "artist"), a, sizeof a);
		art_url(jnum(&d, jget(&d, x, "track_art_id")), 1, art, sizeof art);
		buf_printf(reply, "%s{\"t\":%lld,\"title\":", n++ ? "," : "", jnum(&d, jget(&d, x, "timecode")));
		buf_json_string(reply, t);
		buf_puts(reply, ",\"artist\":");
		buf_json_string(reply, a);
		buf_puts(reply, ",\"art\":");
		buf_json_string(reply, art);
		buf_puts(reply, "}");
	}
	buf_puts(reply, "]}");
	jfree(&d);
	buf_free(&body);
	return 0;
}

/* ------------------------------------------------------------------------------------------------ a show from a place */

#define SHOW_BYTES_PER_SECOND 16000   /* a show is an MP3 of 128 kbit/s throughout */

static int send_all_fd(int fd, const unsigned char *data, size_t len);

/* Send a file's bytes from `offset` on to the player on fd (in a process of its own): one GET with a Range on a new
   connection, the reply's body passed on as it comes. A transfer that does not reach the file's end is ended with a
   reset, so that the player reports a failed track and not a finished one. */
static void relay_range(int fd, const char *url, long long offset)
{
	static const char head[] = "HTTP/1.0 200 OK\r\nContent-Type: audio/mpeg\r\nCache-Control: no-store\r\n"
				   "Connection: close\r\n\r\n";
	static const char fail[] = "HTTP/1.0 502 Bad Gateway\r\nContent-Length: 0\r\nConnection: close\r\n\r\n";
	conn_t c = { 0 };
	buf_t request = { 0 };
	char host[128], headers[8192], *end, *line;
	const char *path;
	unsigned char io[16384];
	size_t have = 0, body_start;
	long long left = -1;
	int rc, status = 0, sent_head = 0, whole = 0;
	if (split_url(url, host, sizeof host, &path) || conn_open(&c, host))
		goto out;
	buf_printf(&request, "GET %s HTTP/1.1\r\nHost: %s\r\nUser-Agent: %s\r\nAccept: */*\r\nAccept-Encoding: identity\r\n"
		   "Range: bytes=%lld-\r\nConnection: close\r\n\r\n", path, host, AGENT, offset);
	if (!request.data)
		goto out;
	for (have = 0; have < request.len;) {
		rc = mbedtls_ssl_write(&c.ssl, request.data + have, request.len - have);
		if (rc > 0)
			have += (size_t)rc;
		else if (rc != MBEDTLS_ERR_SSL_WANT_READ && rc != MBEDTLS_ERR_SSL_WANT_WRITE)
			goto out;
	}
	for (have = 0;;) {
		rc = mbedtls_ssl_read(&c.ssl, (unsigned char *)headers + have, sizeof headers - 1 - have);
		if (rc == MBEDTLS_ERR_SSL_WANT_READ || rc == MBEDTLS_ERR_SSL_WANT_WRITE)
			continue;
		if (rc <= 0)
			goto out;
		have += (size_t)rc;
		headers[have] = 0;
		end = strstr(headers, "\r\n\r\n");
		if (end)
			break;
		if (have == sizeof headers - 1)
			goto out;
	}
	body_start = (size_t)(end + 4 - headers);
	end[2] = 0;
	line = strchr(headers, ' ');
	status = line ? atoi(line + 1) : 0;
	for (line = headers; line; line = strstr(line, "\r\n") ? strstr(line, "\r\n") + 2 : NULL)
		if (!strncasecmp(line, "Content-Length:", 15))
			left = atoll(line + 15);
	if (status != 206 && !(status == 200 && offset == 0)) {
		logf_("show: HTTP %d for the place asked", status);
		goto out;
	}
	if (send_all_fd(fd, (const unsigned char *)head, sizeof head - 1))
		goto out;
	sent_head = 1;
	if (have > body_start) {
		if (send_all_fd(fd, (const unsigned char *)headers + body_start, have - body_start)) {
			whole = 1;      /* the player closed: nothing to report */
			goto out;
		}
		if (left >= 0)
			left -= (long long)(have - body_start);
	}
	for (;;) {
		if (left == 0) {
			whole = 1;
			break;
		}
		rc = mbedtls_ssl_read(&c.ssl, io, sizeof io);
		if (rc == MBEDTLS_ERR_SSL_WANT_READ || rc == MBEDTLS_ERR_SSL_WANT_WRITE)
			continue;
		if (rc <= 0) {
			whole = left < 0;       /* no length given: the server's close is the end */
			break;
		}
		if (send_all_fd(fd, io, (size_t)rc)) {
			whole = 1;
			break;
		}
		if (left >= 0)
			left -= rc;
	}
	logf_("show: sent from byte %lld, %s", offset, whole ? "to its end or the player's close" : "cut short");
out:
	if (!sent_head)
		send_all_fd(fd, (const unsigned char *)fail, sizeof fail - 1);
	else if (!whole) {
		struct linger reset = { 1, 0 };
		setsockopt(fd, SOL_SOCKET, SO_LINGER, &reset, sizeof reset);
	}
	buf_free(&request);
	conn_close(&c);
}

/* the address of a show's MP3, asked for again (the one given earlier expires) */
static int show_stream(long long id, char *url, size_t size)
{
	buf_t body = { 0 };
	jdoc_t d;
	char path[80], stream[1024];
	snprintf(path, sizeof path, "/api/bcweekly/3/get?id=%lld", id);
	if (bc_json("GET", path, NULL, &body, &d)) {
		buf_free(&body);
		return -1;
	}
	jstr(&d, jpath(&d, 0, "audio_stream.mp3-128"), stream, sizeof stream);
	jfree(&d);
	buf_free(&body);
	if (strncmp(stream, "http", 4))
		return -1;
	resolve_stream(stream, url, size);
	return strncmp(url, "https://", 8) ? -1 : 0;
}

/* the track to play after `last` (0: the first, or the chosen album or track) */
static int next_track(const char *sid_in, long long last, buf_t *reply)
{
	char sid[220];
	const char *at = strchr(sid_in, '@');
	int i, fresh = strcmp(play.sid, sid_in) != 0 || !last;
	copy_text(sid, sizeof sid, sid_in, at ? (size_t)(at - sid_in) : strlen(sid_in));
	if (!strncmp(sid, "wk:", 3))
		return last ? -1 : weekly_show(atoll(sid + 3), reply);   /* a show is one item: nothing follows it */
	if (fresh) {
		long long start_track = 0;
		int start_album = 0;
		album_free(&play.album);
		memset(&play, 0, sizeof play);
		copy_text(play.sid, sizeof play.sid, sid_in, strlen(sid_in));
		if (!strncmp(sid, "al:", 3)) {
			copy_text(play.albums[0], sizeof play.albums[0], sid, strlen(sid));
			play.nalbums = 1;
			if (at)
				start_track = atoll(at + 1);
		} else {
			if (strcmp(shown.sid, sid) || !shown.n || time(NULL) - shown.at > 1800) {
				list_t l;
				int failed = load_list(sid, &l);
				list_free(&l);
				if (failed || strcmp(shown.sid, sid))
					return -1;
			}
			for (i = 0; i < shown.n && play.nalbums < MAX_ALBUMS; i++) {
				copy_text(play.albums[play.nalbums], sizeof play.albums[0], shown.albums[i],
					  strlen(shown.albums[i]));
				if (at && !strcmp(play.albums[play.nalbums], at + 1))
					start_album = play.nalbums;
				play.nalbums++;
			}
		}
		if (open_album_at(start_album, start_track))
			return -1;
		if (last)       /* the helper restarted while a track played: go on after it */
			for (i = 0; i < play.album.count; i++)
				if (play.album.tracks[i].id == last)
					play.ti = i + 1;
	} else {
		for (i = 0; i < play.album.count; i++)
			if (play.album.tracks[i].id == last)
				break;
		play.ti = i < play.album.count ? i + 1 : play.ti + 1;
	}
	if (play.ti >= play.album.count) {
		if (open_album_at(play.ai + 1, 0)) {
			logf_("list over");
			return -1;
		}
	}
	{
		const track_t *t = &play.album.tracks[play.ti];
		const track_t *after = play.ti + 1 < play.album.count ? &play.album.tracks[play.ti + 1] : NULL;
		track_reply(reply, t, after, play.album.sid);
	}
	return 0;
}

/* ------------------------------------------------------------------------------------------------ the server */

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

static int g_listener = -1;
static volatile pid_t show_pid;      /* the process sending a show from a place; 0 once it has ended */

/* a show's process has ended: collected here and its number forgotten, so that the number is never sent a signal
   after its process is gone */
static void on_child(int sig)
{
	int saved = errno;
	pid_t pid;
	(void)sig;
	while ((pid = waitpid(-1, NULL, WNOHANG)) > 0)
		if (pid == show_pid)
			show_pid = 0;
	errno = saved;
}

/* GET /show?id=<show>&at=<seconds>: the show's MP3 from that second on (a show cut by the network goes on from its
   place); one at a time, each in its own process */
static void serve_show(int fd, const char *target)
{
	static char url[2048];
	char value[64];
	long long id, at;
	sigset_t child, before;
	pid_t pid;
	query_value(target, "id", value, sizeof value);
	id = atoll(value);
	query_value(target, "at", value, sizeof value);
	at = atoll(value);
	if (id <= 0 || at < 0 || at > 86400) {
		send_reply(fd, 400, "{\"error\":\"no show\"}");
		return;
	}
	sigemptyset(&child);
	sigaddset(&child, SIGCHLD);
	sigprocmask(SIG_BLOCK, &child, &before);
	if (show_pid > 0)
		kill(show_pid, SIGTERM);
	show_pid = 0;
	sigprocmask(SIG_SETMASK, &before, NULL);
	if (show_stream(id, url, sizeof url)) {
		send_reply(fd, 502, "{\"error\":\"no show\"}");
		return;
	}
	sigprocmask(SIG_BLOCK, &child, &before);
	pid = fork();
	if (pid == 0) {
		signal(SIGCHLD, SIG_DFL);
		sigprocmask(SIG_SETMASK, &before, NULL);
		if (g_listener >= 0)
			close(g_listener);
		if (bc_conn.open && bc_conn.net.fd >= 0)
			close(bc_conn.net.fd);  /* the helper's own connection, inherited: closed here without a word */
		bc_conn.open = 0;
		mbedtls_ctr_drbg_reseed(&drbg, (const unsigned char *)&id, sizeof id);
		relay_range(fd, url, at * SHOW_BYTES_PER_SECOND);
		close(fd);
		_exit(0);
	}
	if (pid > 0)
		show_pid = pid;
	sigprocmask(SIG_SETMASK, &before, NULL);
	if (pid < 0)
		send_reply(fd, 502, "{\"error\":\"no process\"}");
}

static void serve_client(int fd)
{
	char req[4096], target[3000], value[1200], last[64];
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
	if (!strcmp(target, "/health")) {
		snprintf(value, sizeof value, "{\"ok\":true,\"version\":\"%s\"}", VERSION);
		send_reply(fd, 200, value);
	} else if (!strncmp(target, "/show?", 6)) {
		serve_show(fd, target);
	} else if (!strncmp(target, "/list?", 6)) {
		list_t l;
		query_value(target, "sid", value, sizeof value);
		if (load_list(value, &l) == 0) {
			list_json(&l, &reply);
			send_reply(fd, 200, (const char *)reply.data);
		} else {
			send_reply(fd, 502, "{\"error\":\"Bandcamp did not answer\"}");
		}
		list_free(&l);
	} else if (!strncmp(target, "/next?", 6)) {
		query_value(target, "sid", value, sizeof value);
		query_value(target, "last", last, sizeof last);
		if (!value[0])
			send_reply(fd, 400, "{\"error\":\"no sid\"}");
		else if (next_track(value, atoll(last), &reply) == 0 && reply.data)
			send_reply(fd, 200, (const char *)reply.data);
		else
			send_reply(fd, 502, "{\"error\":\"no track\"}");
	} else {
		send_reply(fd, 404, "{\"error\":\"unknown\"}");
	}
	buf_free(&reply);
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
	/* the helper's own number, written only once it listens (the applet looks for the helper by this file, not by
	   name, which a show's process also bears) */
	if (pid_file) {
		FILE *f = fopen(pid_file, "w");
		if (f) {
			fprintf(f, "%ld\n", (long)getpid());
			fclose(f);
		}
	}
	logf_("bcrelay %s listening on 127.0.0.1:%d; stream addresses are not logged", VERSION, g_port);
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
	static const char *json = "{\"a\":[1,{\"kind\":\"x\",\"t\":\"x\\u00e9\\\"y\"}],\"b\":{\"c\":true,\"d\":null}}";
	jdoc_t d;
	char text[64], art[160];
	int json_ok, art_ok, url_ok;
	long long band = 0, id = 0;
	char type = 0;
	json_ok = jparse(&d, json, strlen(json)) == 0 &&
		  jnum(&d, d.n[jget(&d, 0, "a")].child) == 1 &&
		  !strcmp(jstr(&d, jget(&d, d.n[d.n[jget(&d, 0, "a")].child].next, "t"), text, sizeof text), "x\xc3\xa9\"y") &&
		  !strcmp(jstr(&d, jpath(&d, 0, "b.c"), text, sizeof text), "true") &&
		  !strcmp(jstr(&d, jpath(&d, 0, "b.d"), text, sizeof text), "");
	jfree(&d);
	art_url(458461604, 1, art, sizeof art);
	art_ok = !strcmp(art, "https://f4.bcbits.com/img/a0458461604_7.jpg");
	url_ok = sscanf("al:2476295624:682985486:a@764029069", "al:%lld:%lld:%c", &band, &id, &type) == 3 &&
		 band == 2476295624LL && id == 682985486LL && type == 'a';
	printf("selftest: json=%d art=%d sid=%d\n", json_ok, art_ok, url_ok);
	printf("selftest: %s\n", json_ok && art_ok && url_ok ? "PASS" : "FAIL");
	return json_ok && art_ok && url_ok ? 0 : 1;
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
		else if (!strcmp(argv[i], "--selftest"))
			return selftest();
		else {
			fprintf(stderr, "unknown or incomplete argument\n");
			return 2;
		}
	}
	if (serve && ca)
		return run_server(ca, pid_file);
	fprintf(stderr, "usage: bcrelay --serve --ca <cacert.pem> [--port 17894] [--pidfile <file>]\n       bcrelay --selftest\n");
	return 2;
}
