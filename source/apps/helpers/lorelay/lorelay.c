/* lorelay.c - native LiveOne anonymous signed-session client: recover public-script keys in memory, bootstrap OAuth and WSToken, validate HLS, serve loopback /next */
#include <ctype.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#ifndef _WIN32
#include <errno.h>
#include <netdb.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <unistd.h>
#endif

#include "mbedtls/base64.h"
#include "mbedtls/ctr_drbg.h"
#include "mbedtls/entropy.h"
#include "mbedtls/net_sockets.h"
#include "mbedtls/platform.h"
#include "mbedtls/sha1.h"
#include "mbedtls/ssl.h"
#include "mbedtls/x509_crt.h"
#include "psa/crypto.h"

#define SCRIPT_HOST "cdn.liveone.com"
/* the script's address is read from the home page (its build number changes over time); this one is used only
   when the page names none */
#define SCRIPT_PATH "/s=4.0.1492/js/concat.js"
#define PAGE_HOST "www.liveone.com"
#define API_HOST "api.liveone.com"
#define SAPI_HOST "sapi.slacker.com"
#define SLACKER_HOST "slacker.liveone.com"
#define AGENT "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/142.0.0.0 Safari/537.36"
#define TOKEN 4096
#define URL_SIZE 8192
#define TEXT 512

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
	char text[8192];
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
	c = tolower((unsigned char)c);
	return c >= 'a' && c <= 'f' ? c - 'a' + 10 : -1;
}

static char *decode_hex(const char *hex, size_t len)
{
	size_t i;
	char *out;
	if (!len || len % 3)
		return NULL;
	out = malloc(len / 3 + 1);
	if (!out)
		return NULL;
	for (i = 0; i < len; i += 3) {
		int a = hex_value(hex[i]), b = hex_value(hex[i + 1]), c = hex_value(hex[i + 2]);
		if (a < 0 || b < 0 || c < 0) {
			free(out);
			return NULL;
		}
		out[i / 3] = (char)((a << 8) | (b << 4) | c);
	}
	out[len / 3] = 0;
	return out;
}

static char *resolve_key(const char *hex, size_t len)
{
	char *current = decode_hex(hex, len);
	int depth;
	for (depth = 0; current && depth < 6; depth++) {
		char *mark = strstr(current, "var str"), *start, *end, *next;
		if (!mark)
			break;
		mark = strchr(mark, '=');
		if (!mark)
			break;
		start = strchr(mark, '"');
		if (!start)
			break;
		start++;
		end = strchr(start, '"');
		if (!end)
			break;
		next = decode_hex(start, (size_t)(end - start));
		free(current);
		current = next;
	}
	return current;
}

static int sha1_hex(const char *key, const char *data, char out[41])
{
	buf_t input = { 0 };
	unsigned char digest[20];
	size_t digest_len = 0;
	int i;
	psa_status_t rc;
	if (buf_puts(&input, key) || buf_puts(&input, data))
		return -1;
	rc = psa_hash_compute(PSA_ALG_SHA_1, input.data, input.len, digest, sizeof digest, &digest_len);
	buf_free(&input);
	if (rc != PSA_SUCCESS || digest_len != sizeof digest)
		return -1;
	for (i = 0; i < 20; i++)
		sprintf(out + i * 2, "%02x", digest[i]);
	out[40] = 0;
	return 0;
}

static int base64_text(const char *input, char *out, size_t size)
{
	size_t len = 0;
	if (mbedtls_base64_encode((unsigned char *)out, size, &len,
				  (const unsigned char *)input, strlen(input)))
		return -1;
	out[len] = 0;
	return 0;
}

static int url_encode(const char *in, int keep_slash, char *out, size_t size)
{
	static const char hex[] = "0123456789ABCDEF";
	size_t n = 0;
	for (; *in; in++) {
		unsigned char c = (unsigned char)*in;
		int safe = isalnum(c) || c == '-' || c == '_' || c == '.' || c == '~' || (keep_slash && c == '/');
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

static void xml_decode(const char *in, size_t len, char *out, size_t size)
{
	buf_t value = { 0 };
	size_t i = 0;
	while (i < len) {
		if (in[i] == '&') {
			const char *semi = memchr(in + i, ';', len - i);
			if (semi) {
				size_t entity = (size_t)(semi - (in + i + 1));
				const char *p = in + i + 1;
				if (entity == 3 && !memcmp(p, "amp", 3)) {
					buf_puts(&value, "&");
					i += entity + 2;
					continue;
				}
				if (entity == 2 && !memcmp(p, "lt", 2)) {
					buf_puts(&value, "<");
					i += entity + 2;
					continue;
				}
				if (entity == 2 && !memcmp(p, "gt", 2)) {
					buf_puts(&value, ">");
					i += entity + 2;
					continue;
				}
				if (entity == 4 && !memcmp(p, "quot", 4)) {
					buf_puts(&value, "\"");
					i += entity + 2;
					continue;
				}
				if (entity == 4 && !memcmp(p, "apos", 4)) {
					buf_puts(&value, "'");
					i += entity + 2;
					continue;
				}
			}
		}
		buf_add(&value, in + i, 1);
		i++;
	}
	copy_text(out, size, (const char *)value.data, value.len);
	buf_free(&value);
}

static int xml_attr(const char *tag, const char *name, char *out, size_t size)
{
	const char *end = strchr(tag, '>'), *p = tag;
	size_t name_len = strlen(name);
	while (p && *p && (!end || p < end)) {
		p = strstr(p, name);
		if (!p || (end && p >= end))
			return -1;
		if ((p == tag || isspace((unsigned char)p[-1])) && p[name_len] == '=' &&
		    (p[name_len + 1] == '"' || p[name_len + 1] == '\'')) {
			char quote = p[name_len + 1];
			const char *start = p + name_len + 2, *stop = strchr(start, quote);
			if (!stop || (end && stop > end))
				return -1;
			xml_decode(start, (size_t)(stop - start), out, size);
			return 0;
		}
		p += name_len;
	}
	return -1;
}

static int xml_element(const char *start, const char *limit, const char *name, char *out, size_t size)
{
	char open[80], close[80];
	const char *a, *b, *z;
	snprintf(open, sizeof open, "<%s>", name);
	snprintf(close, sizeof close, "</%s>", name);
	a = strstr(start, open);
	if (!a || (limit && a >= limit))
		return -1;
	a += strlen(open);
	b = strstr(a, close);
	if (!b || (limit && b > limit))
		return -1;
	z = b;
	while (z > a && isspace((unsigned char)z[-1]))
		z--;
	while (a < z && isspace((unsigned char)*a))
		a++;
	xml_decode(a, (size_t)(z - a), out, size);
	return 0;
}

static int json_value(const char *body, const char *key, char *out, size_t size)
{
	char pattern[100];
	const char *p = body, *start;
	snprintf(pattern, sizeof pattern, "\"%s\"", key);
	while ((p = strstr(p, pattern)) != NULL) {
		p += strlen(pattern);
		while (isspace((unsigned char)*p))
			p++;
		if (*p++ != ':')
			continue;
		while (isspace((unsigned char)*p))
			p++;
		if (*p == '"') {
			buf_t value = { 0 };
			p++;
			while (*p && *p != '"') {
				if (*p == '\\' && p[1]) {
					p++;
					if (*p == 'n')
						buf_puts(&value, "\n");
					else if (*p == 'r')
						buf_puts(&value, "\r");
					else if (*p == 't')
						buf_puts(&value, "\t");
					else
						buf_add(&value, p, 1);
					p++;
				} else {
					buf_add(&value, p, 1);
					p++;
				}
			}
			if (*p != '"') {
				buf_free(&value);
				return -1;
			}
			copy_text(out, size, (const char *)value.data, value.len);
			buf_free(&value);
			return 0;
		}
		start = p;
		while (*p && *p != ',' && *p != '}' && !isspace((unsigned char)*p))
			p++;
		copy_text(out, size, start, (size_t)(p - start));
		return *start ? 0 : -1;
	}
	return -1;
}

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
	rc = mbedtls_ctr_drbg_seed(&drbg, mbedtls_entropy_func, &entropy, (const unsigned char *)"lorelay", 7);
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

#define MAX_COOKIES 32
typedef struct {
	char host[80], name[64];
	char *value;
} cookie_t;
typedef struct {
	cookie_t item[MAX_COOKIES];
	int count;
} cookie_jar_t;

static int cookie_host_matches(const char *domain, const char *host)
{
	size_t domain_len, host_len;
	if (!strcmp(domain, host))
		return 1;
	if (domain[0] != '.')
		return 0;
	domain_len = strlen(domain);
	host_len = strlen(host);
	return host_len >= domain_len && !strcmp(host + host_len - domain_len, domain);
}

static void cookie_set(cookie_jar_t *jar, const char *host, const char *name, size_t name_len,
		       const char *value, size_t value_len)
{
	int i;
	if (!jar || !name_len || name_len >= sizeof jar->item[0].name)
		return;
	for (i = 0; i < jar->count; i++)
		if (!strcmp(jar->item[i].host, host) && strlen(jar->item[i].name) == name_len &&
		    !memcmp(jar->item[i].name, name, name_len))
			break;
	if (i == jar->count) {
		if (jar->count == MAX_COOKIES)
			return;
		jar->count++;
	}
	snprintf(jar->item[i].host, sizeof jar->item[i].host, "%s", host);
	copy_text(jar->item[i].name, sizeof jar->item[i].name, name, name_len);
	free(jar->item[i].value);
	jar->item[i].value = malloc(value_len + 1);
	if (jar->item[i].value) {
		memcpy(jar->item[i].value, value, value_len);
		jar->item[i].value[value_len] = 0;
	}
}

static void parse_headers(char *headers, const char *host, cookie_jar_t *jar, int *status,
			  long long *length, int *chunked)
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
		} else if (!strncasecmp(line, "Set-Cookie:", 11)) {
			char *p = line + 11, *eq, *semi, *part, domain[80];
			domain[0] = 0;
			while (*p == ' ')
				p++;
			eq = strchr(p, '=');
			semi = strchr(p, ';');
			if (!semi)
				semi = p + strlen(p);
			part = semi;
			while (*part) {
				char *stop;
				while (*part == ';' || *part == ' ')
					part++;
				stop = strchr(part, ';');
				if (!stop)
					stop = part + strlen(part);
				if (!strncasecmp(part, "Domain=", 7)) {
					char *value = part + 7;
					if (*value == '.')
						copy_text(domain, sizeof domain, value, (size_t)(stop - value));
					else {
						domain[0] = '.';
						copy_text(domain + 1, sizeof domain - 1, value, (size_t)(stop - value));
					}
				}
				part = stop;
			}
			if (eq && eq < semi)
				cookie_set(jar, domain[0] ? domain : host, p, (size_t)(eq - p), eq + 1, (size_t)(semi - eq - 1));
		}
	}
}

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

static int https_request(const char *method, const char *host, const char *path, const char *content_type,
			 const char *body, const char *extra, cookie_jar_t *jar, buf_t *out, int *status)
{
	mbedtls_net_context net;
	mbedtls_ssl_context ssl;
	buf_t request = { 0 };
	char *headers = NULL;
	unsigned char *io = NULL;
	size_t have = 0, header_cap = 65536, body_start = 0;
	long long left = -1;
	int rc = -1, result = -1, chunked = 0, done = 0, cstate = 0;
	size_t cleft = 0, csize_len = 0;
	char csize[24];
	if (!tls_ready)
		return -1;
	mbedtls_net_init(&net);
	mbedtls_ssl_init(&ssl);
	buf_printf(&request, "%s %s HTTP/1.1\r\nHost: %s\r\nUser-Agent: %s\r\n", method, path, host, AGENT);
	buf_puts(&request, "Accept-Encoding: identity\r\nOrigin: https://www.liveone.com\r\n"
		 "Referer: https://www.liveone.com/\r\nConnection: close\r\n");
	if (extra)
		buf_puts(&request, extra);
	if (jar) {
		int i, any = 0;
		for (i = 0; i < jar->count; i++)
			if (cookie_host_matches(jar->item[i].host, host) && jar->item[i].value) {
				if (!any)
					buf_puts(&request, "Cookie: ");
				else
					buf_puts(&request, "; ");
				buf_printf(&request, "%s=%s", jar->item[i].name, jar->item[i].value);
				any = 1;
			}
		if (any)
			buf_puts(&request, "\r\n");
	}
	if (body) {
		buf_printf(&request, "Content-Type: %s\r\nContent-Length: %u\r\n", content_type, (unsigned)strlen(body));
	}
	buf_puts(&request, "\r\n");
	if (body)
		buf_puts(&request, body);
	if (!request.data || net_connect_deadline(&net, host, "443", CONNECT_MS) ||
	    mbedtls_ssl_setup(&ssl, &tls_config) || mbedtls_ssl_set_hostname(&ssl, host))
		goto out;
	mbedtls_ssl_set_bio(&ssl, &net, mbedtls_net_send, mbedtls_net_recv, mbedtls_net_recv_timeout);
	while ((rc = mbedtls_ssl_handshake(&ssl)) != 0)
		if (rc != MBEDTLS_ERR_SSL_WANT_READ && rc != MBEDTLS_ERR_SSL_WANT_WRITE)
			goto out;
	for (have = 0; have < request.len;) {
		rc = mbedtls_ssl_write(&ssl, request.data + have, request.len - have);
		if (rc > 0)
			have += (size_t)rc;
		else if (rc != MBEDTLS_ERR_SSL_WANT_READ && rc != MBEDTLS_ERR_SSL_WANT_WRITE)
			goto out;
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
		if (rc <= 0)
			goto out;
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
	parse_headers(headers, host, jar, status, &left, &chunked);
	{
		const unsigned char *p = (const unsigned char *)headers + body_start;
		size_t n = have - body_start;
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
				if (chunked || left > 0)
					goto out;
				break;
			}
			p = io;
			n = (size_t)rc;
		}
	}
	result = 0;
out:
	mbedtls_ssl_free(&ssl);
	mbedtls_net_free(&net);
	buf_free(&request);
	free(headers);
	free(io);
	return result;
}

typedef struct {
	char sign_key[64], oauth_key[64], account_key[64];
	char token_client[16], oauth_client[64], site[32], partner[32];
	char account_client[64], version[32], client[96], xscid[160], account_xscid[160];
} config_t;

typedef struct {
	char url[URL_SIZE], title[TEXT], artist[TEXT], tid[128], fid[128], upnext[TEXT];
	char album[TEXT], art[1024], nextart[1024];
	int tlen, skips;
	int mp3;        /* a plain MP3 file (format MP3_*, container NONE), not an HLS playlist */
	int advert;     /* an item of type "ad" */
} track_t;

typedef struct {
	config_t cfg;
	cookie_jar_t cookies;
	char device_id[64];
	char account_id[64], login_token[256], account_access[TOKEN], slacker_access[TOKEN], ws_token[TOKEN];
	track_t previous;
	char error[200];
	int ready;
	/* the visitor kept between starts (LiveOne's own app keeps its anonymous visitor):
	   the file holding the device id, the account id and the login token, and whether they were read from it */
	char state_path[512];
	char refresh_token[TOKEN];
	int resume;
	int mp3_only;
	/* An account, when the listener signed in with one (optional: with none the visitor above plays). Its device
	   id, account id and refresh token are kept in a second file beside the visitor's, which is left as it is,
	   so that signing out goes back to the same visitor. The password is never kept. */
	char visitor_path[512], account_path[540];
	int signed_in;          /* state_path is the account's file */
	int direct;             /* a login token is in hand: go straight to the grant */
	char tier[16];          /* the tier the service named at the last sign-in (0 visitor, 1 free, 5 Plus, 10 Premium) */
	char config_path[560];  /* the script values kept (<state>.config) */
	int cfg_kept;           /* cfg was read from that file, not from the script in this run */
	time_t cfg_tried;       /* when the script was last read again after a failed sign-in */
} session_t;

static int sign_in(session_t *s);

/* The kept visitor: three lines, device id, account id, refresh token (what LiveOne's own app keeps and signs in
   with: grant_type=refresh_token; a login token did not serve twice, measured). Written with rights for the
   creating user alone where the system has them; never logged. */
static int state_load(session_t *s)
{
	FILE *f;
	static char line[3][TOKEN];
	int i;
	if (!s->state_path[0] || !(f = fopen(s->state_path, "r")))
		return -1;
	for (i = 0; i < 3; i++) {
		size_t n;
		if (!fgets(line[i], sizeof line[i], f)) {
			fclose(f);
			return -1;
		}
		n = strlen(line[i]);
		while (n && (line[i][n - 1] == '\n' || line[i][n - 1] == '\r'))
			line[i][--n] = 0;
		if (!n) {
			fclose(f);
			return -1;
		}
	}
	fclose(f);
	copy_text(s->device_id, sizeof s->device_id, line[0], strlen(line[0]));
	copy_text(s->account_id, sizeof s->account_id, line[1], strlen(line[1]));
	copy_text(s->refresh_token, sizeof s->refresh_token, line[2], strlen(line[2]));
	memset(line, 0, sizeof line);
	return 0;
}

static void state_save(session_t *s)
{
	FILE *f;
	char temp[540];
	if (!s->state_path[0] || !s->refresh_token[0])
		return;
	snprintf(temp, sizeof temp, "%s.new", s->state_path);
	if (!(f = fopen(temp, "w"))) {
		printf("kept visitor: the file could not be written\n");
		return;
	}
#ifndef _WIN32
	chmod(temp, 0600);
#endif
	fprintf(f, "%s\n%s\n%s\n", s->device_id, s->account_id, s->refresh_token);
	fclose(f);
	remove(s->state_path);
	if (rename(temp, s->state_path))
		printf("kept visitor: the file could not be put in place\n");
	else
		printf("%s: saved\n", s->signed_in ? "account" : "kept visitor");
}

/* the account is given up: its file removed, the visitor's file read again (resume says whether one was there) */
static void account_drop(session_t *s)
{
	if (s->account_path[0])
		remove(s->account_path);
	s->signed_in = 0;
	s->tier[0] = 0;
	s->refresh_token[0] = 0;
	copy_text(s->state_path, sizeof s->state_path, s->visitor_path, strlen(s->visitor_path));
	s->resume = state_load(s) == 0;
}

static int js_field(const char *start, const char *name, char *out, size_t size)
{
	const char *p = start;
	while ((p = strstr(p, name)) != NULL) {
		const char *end;
		p += strlen(name);
		while (isspace((unsigned char)*p))
			p++;
		if (*p != ':')
			continue;
		p++;
		while (isspace((unsigned char)*p))
			p++;
		if (*p == '"' || *p == '\'') {
			char quote = *p++;
			end = strchr(p, quote);
		} else {
			end = p;
			while (*end && *end != ',' && *end != '}' && !isspace((unsigned char)*end))
				end++;
		}
		if (!end)
			return -1;
		copy_text(out, size, p, (size_t)(end - p));
		return 0;
	}
	return -1;
}

static int packed_key(const char *start, const char *name, char *out, size_t size)
{
	const char *p = strstr(start, name), *end;
	char *key;
	if (!p)
		return -1;
	p = strchr(p, '"');
	if (!p)
		return -1;
	p++;
	end = strchr(p, '"');
	if (!end)
		return -1;
	key = resolve_key(p, (size_t)(end - p));
	if (!key)
		return -1;
	copy_text(out, size, key, strlen(key));
	free(key);
	return *out ? 0 : -1;
}

/* the values built from the recovered ones */
static void config_derive(config_t *cfg)
{
	snprintf(cfg->client, sizeof cfg->client, "webplayer_en_8.%s_lxl", cfg->version);
	snprintf(cfg->xscid, sizeof cfg->xscid, "00_webplayer_en_8.%s_site:slacker,partner:lxl", cfg->version);
	snprintf(cfg->account_xscid, sizeof cfg->account_xscid, "00_%s_en_%s", cfg->account_client, cfg->version);
}

static int config_complete(const config_t *cfg)
{
	return strlen(cfg->sign_key) == 16 && strlen(cfg->oauth_key) == 20 && strlen(cfg->account_key) == 20 &&
	       cfg->token_client[0] && cfg->oauth_client[0] && cfg->site[0] && cfg->partner[0] &&
	       cfg->account_client[0] && cfg->version[0];
}

static int load_config(config_t *cfg, buf_t *script)
{
	const char *base = (const char *)script->data, *slacker;
	memset(cfg, 0, sizeof *cfg);
	slacker = strstr(base, "slackerConfig={");
	if (!slacker) {
		printf("config stage failed: player configuration\n");
		return -1;
	}
	if (packed_key(slacker, "K:\"", cfg->sign_key, sizeof cfg->sign_key) ||
	    packed_key(slacker, "OAUTH_K:\"", cfg->oauth_key, sizeof cfg->oauth_key) ||
	    packed_key(base, "__constructor(){CONFIG.K=\"", cfg->account_key, sizeof cfg->account_key)) {
		printf("config stage failed: key recovery (lengths %d/%d/%d)\n",
		       (int)strlen(cfg->sign_key), (int)strlen(cfg->oauth_key), (int)strlen(cfg->account_key));
		return -1;
	}
	if (js_field(slacker, "tokenClientId", cfg->token_client, sizeof cfg->token_client)) {
		printf("config stage failed: tokenClientId\n");
		return -1;
	}
	if (js_field(slacker, "oauthClient", cfg->oauth_client, sizeof cfg->oauth_client)) {
		printf("config stage failed: oauthClient\n");
		return -1;
	}
	if (js_field(slacker, "site", cfg->site, sizeof cfg->site)) {
		printf("config stage failed: site\n");
		return -1;
	}
	if (js_field(slacker, "stationtree", cfg->partner, sizeof cfg->partner)) {
		printf("config stage failed: stationtree\n");
		return -1;
	}
	{
		const char *p = strstr(base, "this.client=\""), *end;
		if (!p)
			return -1;
		p += strlen("this.client=\"");
		end = strchr(p, '"');
		if (!end)
			return -1;
		copy_text(cfg->account_client, sizeof cfg->account_client, p, (size_t)(end - p));
	}
	{
		const char *v = strstr(base, "App Version: "), *end;
		if (!v)
			return -1;
		v += strlen("App Version: ");
		end = v;
		while (isdigit((unsigned char)*end) || *end == '.')
			end++;
		copy_text(cfg->version, sizeof cfg->version, v, (size_t)(end - v));
	}
	config_derive(cfg);
	return config_complete(cfg) ? 0 : -1;
}

/* The values recovered from LiveOne's web script (2.7 MB, decrypted and held in one buffer) are kept in a file
   beside the visitor's (<state>.config), so that the script is not downloaded at every start; it is read only
   when that file is missing or a sign-in with its values fails; its address is read from LiveOne's home page. */
static const char *config_names[] = { "sign_key", "oauth_key", "account_key", "token_client", "oauth_client",
				      "site", "partner", "account_client", "version" };
#define CONFIG_COUNT ((int)(sizeof config_names / sizeof *config_names))

static char *config_slot(config_t *cfg, int i, size_t *size)
{
	char *slot[] = { cfg->sign_key, cfg->oauth_key, cfg->account_key, cfg->token_client, cfg->oauth_client,
			 cfg->site, cfg->partner, cfg->account_client, cfg->version };
	size_t sizes[] = { sizeof cfg->sign_key, sizeof cfg->oauth_key, sizeof cfg->account_key,
			   sizeof cfg->token_client, sizeof cfg->oauth_client, sizeof cfg->site, sizeof cfg->partner,
			   sizeof cfg->account_client, sizeof cfg->version };
	*size = sizes[i];
	return slot[i];
}

static int config_read(const char *path, config_t *cfg)
{
	FILE *f;
	char line[256];
	config_t c;
	memset(&c, 0, sizeof c);
	if (!path[0] || !(f = fopen(path, "r")))
		return -1;
	while (fgets(line, sizeof line, f)) {
		char *eq = strchr(line, '='), *end;
		int i;
		if (!eq)
			continue;
		*eq++ = 0;
		end = eq + strlen(eq);
		while (end > eq && (end[-1] == '\n' || end[-1] == '\r'))
			*--end = 0;
		for (i = 0; i < CONFIG_COUNT; i++)
			if (!strcmp(line, config_names[i])) {
				size_t size;
				char *slot = config_slot(&c, i, &size);
				copy_text(slot, size, eq, strlen(eq));
			}
	}
	fclose(f);
	if (!config_complete(&c))
		return -1;
	config_derive(&c);
	*cfg = c;
	return 0;
}

static void config_write(const char *path, config_t *cfg)
{
	FILE *f;
	char temp[580];
	int i;
	if (!path[0])
		return;
	snprintf(temp, sizeof temp, "%s.new", path);
	if (!(f = fopen(temp, "w"))) {
		printf("script values: the file could not be written\n");
		return;
	}
#ifndef _WIN32
	chmod(temp, 0600);
#endif
	for (i = 0; i < CONFIG_COUNT; i++) {
		size_t size;
		fprintf(f, "%s=%s\n", config_names[i], config_slot(cfg, i, &size));
	}
	fclose(f);
	remove(path);
	if (rename(temp, path))
		printf("script values: the file could not be put in place\n");
	else
		printf("script values: saved\n");
}

/* the script's address as the home page names it ("//cdn.liveone.com/s=<build>/js/concat.js"), or SCRIPT_PATH */
static void script_path(char *out, size_t size)
{
	buf_t page = { 0 };
	int status = 0;
	const char *tail = "/js/concat.js";
	copy_text(out, size, SCRIPT_PATH, strlen(SCRIPT_PATH));
	if (!https_request("GET", PAGE_HOST, "/", NULL, NULL, NULL, NULL, &page, &status) && status == 200 && page.data) {
		const char *p = strstr((const char *)page.data, SCRIPT_HOST "/s=");
		for (; p; p = strstr(p + 1, SCRIPT_HOST "/s=")) {
			const char *path = p + strlen(SCRIPT_HOST), *end = path;
			while (*end && *end != '"' && *end != '\'' && *end != ' ' && *end != '>' && *end != '?')
				end++;
			if ((size_t)(end - path) > strlen(tail) && (size_t)(end - path) < size &&
			    !strncmp(end - strlen(tail), tail, strlen(tail))) {
				copy_text(out, size, path, (size_t)(end - path));
				break;
			}
		}
	}
	printf("home page: HTTP %d, %u bytes; script at %s\n", status, (unsigned)page.len, out);
	buf_free(&page);
}

/* reads the script, recovers the values into cfg (left as it was on a failure) and keeps them in path */
static int config_fetch(config_t *cfg, const char *path)
{
	buf_t script = { 0 };
	config_t fresh;
	char where[256];
	int status = 0, rc = -1;
	script_path(where, sizeof where);
	if (https_request("GET", SCRIPT_HOST, where, NULL, NULL, NULL, NULL, &script, &status) || status != 200 ||
	    !script.data) {
		printf("public script: HTTP %d\n", status);
		goto out;
	}
	printf("public script: HTTP %d, %u bytes\n", status, (unsigned)script.len);
	if (load_config(&fresh, &script))
		goto out;
	*cfg = fresh;
	config_write(path, cfg);
	rc = 0;
out:
	buf_free(&script);
	return rc;
}

static int make_device_id(session_t *s)
{
	unsigned char value[16];
	int i, n = 0;
	if (mbedtls_ctr_drbg_random(&drbg, value, sizeof value))
		return -1;
	value[6] = (unsigned char)((value[6] & 15) | 64);
	value[8] = (unsigned char)((value[8] & 63) | 128);
	for (i = 0; i < 16; i++) {
		if (i == 4 || i == 6 || i == 8 || i == 10)
			s->device_id[n++] = '-';
		sprintf(s->device_id + n, "%02x", value[i]);
		n += 2;
	}
	s->device_id[n] = 0;
	return 0;
}

static int signed_query(config_t *cfg, const char *query, char *out, size_t size)
{
	buf_t data = { 0 };
	char signature[41];
	int rc = -1;
	if (buf_puts(&data, query) ||
	    buf_printf(&data, "&ki=%s&si=1&ts=%ld", cfg->token_client, (long)time(NULL)) ||
	    sha1_hex(cfg->sign_key, (const char *)data.data, signature))
		goto out;
	rc = snprintf(out, size, "%s&sh=%s", data.data, signature) < (int)size ? 0 : -1;
out:
	buf_free(&data);
	return rc;
}

static int oauth_password(config_t *cfg, char *out, size_t size)
{
	buf_t data = { 0 };
	char signature[41];
	int rc = -1;
	if (buf_puts(&data, cfg->oauth_key) ||
	    buf_printf(&data, "|ki:%s|si:1|ts:%ld", cfg->token_client, (long)time(NULL)) ||
	    sha1_hex(cfg->sign_key, (const char *)data.data, signature))
		goto out;
	rc = snprintf(out, size, "%s|%s", data.data, signature) < (int)size ? 0 : -1;
out:
	buf_free(&data);
	return rc;
}

static int basic_header(const char *client, const char *password, char *out, size_t size)
{
	buf_t input = { 0 };
	char encoded[8192];
	int rc = -1;
	if (buf_printf(&input, "%s:%s", client, password) ||
	    base64_text((const char *)input.data, encoded, sizeof encoded))
		goto out;
	rc = snprintf(out, size, "Basic %s", encoded) < (int)size ? 0 : -1;
out:
	buf_free(&input);
	return rc;
}

static void log_status(const char *stage, int status)
{
	printf("%s: HTTP %d\n", stage, status);
	fflush(stdout);
}

static int fail_http(session_t *s, const char *stage, int status)
{
	snprintf(s->error, sizeof s->error, "%s: HTTP %d", stage, status);
	return -1;
}

static int required_json(session_t *s, const char *stage, buf_t *reply, const char *key, char *out, size_t size)
{
	if (json_value((const char *)reply->data, key, out, size)) {
		snprintf(s->error, sizeof s->error, "%s: required field %s absent", stage, key);
		return -1;
	}
	return 0;
}

static int bootstrap(session_t *s)
{
	buf_t reply = { 0 }, extra = { 0 }, form = { 0 };
	char basic[8192], password[8192], login[256], account[64], granted[64];
	int status = 0, rc = -1;
	if (s->ready)
		return 0;
	/* a kept visitor signs in from its login token; a refusal there falls back to a new registration */
	if (s->resume) {
		printf("%s: signing in\n", s->signed_in ? "account" : "kept visitor");
		goto grant;
	}
	if (s->direct)
		goto grant;                             /* an account's login token is in hand (account_signin) */
fresh:
	if (basic_header(s->cfg.account_client, s->cfg.account_key, basic, sizeof basic) ||
	    buf_printf(&extra, "Authorization: %s\r\nx-scid: %s\r\nx-lxl-client-guid: %s\r\n",
		       basic, s->cfg.account_xscid, s->device_id))
		goto out;
	if (https_request("POST", API_HOST, "/auth/oauth/token", "application/x-www-form-urlencoded",
			  "grant_type=client_credentials", (const char *)extra.data, &s->cookies, &reply, &status))
		goto transport;
	log_status("client-credentials token", status);
	if (status != 200) {
		fail_http(s, "client-credentials token", status);
		goto out;
	}
	if (required_json(s, "client-credentials token", &reply, "access_token", s->account_access, TOKEN))
		goto out;

	buf_free(&reply);
	buf_free(&extra);
	if (buf_printf(&extra, "Authorization: Bearer %s\r\nx-scid: %s\r\nx-lxl-client-guid: %s\r\n",
		       s->account_access, s->cfg.account_xscid, s->device_id) ||
	    https_request("POST", API_HOST, "/account/accounts", "application/json",
			  "{\"registrationType\":\"anonymous\"}", (const char *)extra.data, &s->cookies, &reply, &status))
		goto transport;
	log_status("anonymous registration", status);
	if (status != 200) {
		fail_http(s, "anonymous registration", status);
		goto out;
	}
	if (required_json(s, "anonymous registration", &reply, "accountId", s->account_id, sizeof s->account_id) ||
	    required_json(s, "anonymous registration", &reply, "loginToken", s->login_token, sizeof s->login_token))
		goto out;

	buf_free(&reply);
	buf_free(&extra);
	{
		char elogin[512], eaccount[128];
		if (url_encode(s->login_token, 0, elogin, sizeof elogin) ||
		    url_encode(s->account_id, 0, eaccount, sizeof eaccount) ||
		    buf_printf(&form, "grant_type=anonymous&loginToken=%s&accountId=%s", elogin, eaccount) ||
		    buf_printf(&extra, "Authorization: %s\r\nx-scid: %s\r\nx-lxl-client-guid: %s\r\n",
			       basic, s->cfg.account_xscid, s->device_id) ||
		    https_request("POST", API_HOST, "/auth/oauth/token", "application/x-www-form-urlencoded",
				  (const char *)form.data, (const char *)extra.data, &s->cookies, &reply, &status))
			goto transport;
	}
	log_status("anonymous account token", status);
	if (status != 200) {
		fail_http(s, "anonymous account token", status);
		goto out;
	}
	if (required_json(s, "anonymous account token", &reply, "access_token", s->account_access, TOKEN))
		goto out;

	buf_free(&reply);
	buf_free(&extra);
	if (buf_printf(&extra, "Authorization: Bearer %s\r\nx-scid: %s\r\nx-lxl-client-guid: %s\r\n",
		       s->account_access, s->cfg.account_xscid, s->device_id) ||
	    https_request("POST", SAPI_HOST, "/slacker-account-service/accounts", "application/json", "{}",
			  (const char *)extra.data, &s->cookies, &reply, &status))
		goto transport;
	log_status("Slacker account linking", status);
	if (status != 200 && status != 201) {
		fail_http(s, "Slacker account linking", status);
		goto out;
	}
	if (required_json(s, "Slacker account linking", &reply, "accountId", account, sizeof account) ||
	    required_json(s, "Slacker account linking", &reply, "loginToken", login, sizeof login))
		goto out;
	copy_text(s->account_id, sizeof s->account_id, account, strlen(account));
	copy_text(s->login_token, sizeof s->login_token, login, strlen(login));

	buf_free(&reply);
	buf_free(&extra);
	buf_free(&form);
grant:
	if (oauth_password(&s->cfg, password, sizeof password) ||
	    basic_header(s->cfg.oauth_client, password, basic, sizeof basic)) {
		snprintf(s->error, sizeof s->error, "OAuth signature construction failed");
		goto out;
	}
	{
		char elogin[512], eaccount[128];
		static char erefresh[TOKEN * 3];
		if ((s->resume
		     ? (url_encode(s->refresh_token, 0, erefresh, sizeof erefresh) ||
			buf_printf(&form, "grant_type=refresh_token&refresh_token=%s", erefresh))
		     : (url_encode(s->login_token, 0, elogin, sizeof elogin) ||
			url_encode(s->account_id, 0, eaccount, sizeof eaccount) ||
			buf_printf(&form, "grant_type=login_token&loginToken=%s&accountId=%s", elogin, eaccount))) ||
		    buf_printf(&extra, "Authorization: %s\r\nx-scid: %s\r\nx-lxl-client-guid: %s\r\n",
			       basic, s->cfg.account_xscid, s->device_id) ||
		    https_request("POST", SAPI_HOST, "/auth/oauth/token", "application/x-www-form-urlencoded",
				  (const char *)form.data, (const char *)extra.data, &s->cookies, &reply, &status))
			goto transport;
	}
	log_status("login_token grant", status);
	if (status != 200) {
		if (s->resume && s->signed_in && (status == 400 || status == 401)) {
			/* the account's kept sign-in is no longer taken: the radio goes on as the visitor */
			printf("account: the kept sign-in was refused (HTTP %d); back to the visitor\n", status);
			account_drop(s);
			buf_free(&reply);
			buf_free(&extra);
			buf_free(&form);
			if (s->resume)
				goto grant;
			goto fresh;
		}
		if (s->resume && !s->signed_in) {
			printf("kept visitor: refused; registering a new one\n");
			s->resume = 0;
			s->refresh_token[0] = 0;
			buf_free(&reply);
			buf_free(&extra);
			buf_free(&form);
			goto fresh;
		}
		fail_http(s, "login_token grant", status);
		goto out;
	}
	if (required_json(s, "login_token grant", &reply, "access_token", s->slacker_access, TOKEN))
		goto out;
	/* the account id comes with a first grant; a refresh may leave it out, and the kept one stands */
	if (!json_value((const char *)reply.data, "accountId", granted, sizeof granted) && granted[0])
		copy_text(s->account_id, sizeof s->account_id, granted, strlen(granted));
	else if (!s->resume) {
		snprintf(s->error, sizeof s->error, "login_token grant: required field accountId absent");
		goto out;
	}
	{
		static char fresh_refresh[TOKEN];
		if (!json_value((const char *)reply.data, "refresh_token", fresh_refresh, sizeof fresh_refresh) && fresh_refresh[0])
			copy_text(s->refresh_token, sizeof s->refresh_token, fresh_refresh, strlen(fresh_refresh));
		printf("refresh token: %s\n", s->refresh_token[0] ? "held" : "none given");
		memset(fresh_refresh, 0, sizeof fresh_refresh);
	}

	buf_free(&reply);
	buf_free(&extra);
	if (buf_printf(&extra, "Authorization: Bearer %s\r\nx-scid: %s\r\nx-lxl-client-guid: %s\r\n",
		       s->slacker_access, s->cfg.xscid, s->device_id) ||
	    https_request("POST", SLACKER_HOST, "/wsv1/auth/wstokenbridge", "application/x-www-form-urlencoded", "",
			  (const char *)extra.data, &s->cookies, &reply, &status))
		goto transport;
	log_status("wstokenbridge", status);
	if (status != 200) {
		fail_http(s, "wstokenbridge", status);
		goto out;
	}
	if (xml_element((const char *)reply.data, NULL, "WSToken", s->ws_token, sizeof s->ws_token) || !s->ws_token[0]) {
		snprintf(s->error, sizeof s->error, "wstokenbridge: token absent");
		goto out;
	}
	/* the tier the service gives this session (LiveOne's Android app reads it from its own form of this reply) */
	if (xml_element((const char *)reply.data, NULL, "Tier", s->tier, sizeof s->tier) &&
	    xml_element((const char *)reply.data, NULL, "tier", s->tier, sizeof s->tier))
		s->tier[0] = 0;
	{
		const char *t = s->tier;
		while (*t && isdigit((unsigned char)*t))
			t++;
		if (*t)
			s->tier[0] = 0;                     /* not a number: not shown */
	}
	/* This reply, for the web player's client that the helper presents, holds
	   Response with stime, status and code, and WSToken; no tier. So the tier stays empty until another reply
	   is found to name it. */
	printf("session: %s, tier %s\n", s->signed_in ? "account" : "visitor", s->tier[0] ? s->tier : "not given");
	s->ready = 1;
	rc = 0;
	state_save(s);                              /* each time: a refresh may give a new refresh token */
	/* a later sign-in (a refused session) stays this visitor, by its refresh token */
	s->resume = s->refresh_token[0] ? 1 : 0;
	goto out;
transport:
	snprintf(s->error, sizeof s->error, "%s: TLS or transport failure", "session bootstrap");
out:
	buf_free(&reply);
	buf_free(&extra);
	buf_free(&form);
	memset(basic, 0, sizeof basic);
	memset(password, 0, sizeof password);
	memset(login, 0, sizeof login);
	return rc;
}

static int https_url(const char *url, buf_t *out, int *status)
{
	const char *host, *path;
	char host_name[256];
	if (strncmp(url, "https://", 8))
		return -1;
	host = url + 8;
	path = strchr(host, '/');
	if (!path)
		return -1;
	copy_text(host_name, sizeof host_name, host, (size_t)(path - host));
	printf("native HLS fetch: host=%s path length=%d query=%d\n", host_name, (int)strlen(path),
	       strchr(path, '?') != NULL);
	fflush(stdout);
	return https_request("GET", host_name, path, NULL, NULL, NULL, NULL, out, status);
}

static int hls_url_shape(const char *url)
{
	const char *path, *end;
	if (strncmp(url, "https://", 8))
		return 0;
	path = strstr(url + 8, "/");
	if (!path)
		return 0;
	end = strchr(path, '?');
	if (!end)
		end = path + strlen(path);
	return end - path >= 5 && !memcmp(end - 5, ".m3u8", 5);
}

static int playlist_text_ok(const char *text, int master)
{
	if (!text || strncmp(text, "#EXTM3U", 7) || !strstr(text, "#EXT-X-VERSION:3") || strstr(text, "#EXT-X-KEY"))
		return 0;
	if (master && !strstr(text, "CODECS=\"mp4a.40.2\""))
		return 0;
	if (!master) {
		const char *p = text;
		int segments = 0;
		while (*p) {
			const char *end = strchr(p, '\n');
			if (!end)
				end = p + strlen(p);
			while (p < end && (*p == ' ' || *p == '\t' || *p == '\r'))
				p++;
			if (p + 3 <= end && p[0] != '#' && strstr(p, ".ts") && strstr(p, ".ts") < end)
				segments++;
			p = *end ? end + 1 : end;
		}
		if (!segments)
			return 0;
	}
	return 1;
}

static int validate_hls(const char *url)
{
	buf_t master = { 0 }, media = { 0 };
	int status = 0, rc = -1, transport;
	if (!hls_url_shape(url)) {
		printf("native HLS: URL shape rejected; length=%d https prefix=%d m3u8 marker=%d CDATA=%d\n",
		       (int)strlen(url), !strncmp(url, "https://", 8), strstr(url, ".m3u8") != NULL,
		       !strncmp(url, "<![CDATA[", 9));
		fflush(stdout);
		goto out;
	}
	transport = https_url(url, &master, &status);
	log_status("native master playlist", status);
	if (transport || status != 200 || !playlist_text_ok((const char *)master.data, 1)) {
		printf("native master validation: transport=%d bytes=%u shape=%d\n", transport != 0,
		       (unsigned)master.len, playlist_text_ok((const char *)master.data, 1));
		goto out;
	}
	{
		const char *p = (const char *)master.data, *variant = NULL, *variant_end = NULL;
		while (p && *p) {
			const char *end = strchr(p, '\n');
			if (!end)
				end = p + strlen(p);
			while (p < end && isspace((unsigned char)*p))
				p++;
			if (p < end && *p != '#') {
				variant = p;
				variant_end = end;
				while (variant_end > variant && isspace((unsigned char)variant_end[-1]))
					variant_end--;
				break;
			}
			p = *end ? end + 1 : end;
		}
		if (!variant)
			goto out;
		if (!strncmp(variant, "https://", 8)) {
			char child[URL_SIZE];
			copy_text(child, sizeof child, variant, (size_t)(variant_end - variant));
			if (https_url(child, &media, &status))
				goto out;
		} else {
			char child[URL_SIZE], base[URL_SIZE];
			char *slash;
			char *query_mark;
			copy_text(base, sizeof base, url, strlen(url));
			query_mark = strchr(base, '?');
			if (query_mark)
				*query_mark = 0;
			slash = strrchr(base, '/');
			if (!slash)
				goto out;
			*slash = 0;
			if (snprintf(child, sizeof child, "%s/%.*s", base, (int)(variant_end - variant), variant) >= (int)sizeof child)
				goto out;
			if (https_url(child, &media, &status))
				goto out;
		}
	}
	log_status("native media playlist", status);
	printf("native media validation: bytes=%u shape=%d\n", (unsigned)media.len,
	       playlist_text_ok((const char *)media.data, 0));
	fflush(stdout);
	if (status == 200 && playlist_text_ok((const char *)media.data, 0))
		rc = 0;
out:
	buf_free(&master);
	buf_free(&media);
	return rc;
}

static int next_reply(session_t *s, const char *station, const char *last, const char *fid,
		      const char *end, const char *length, const char *elapsed, track_t *track)
{
	buf_t query = { 0 }, extra = { 0 }, reply = { 0 };
	char values[12][URL_SIZE];
	char signature_query[16384];
	const char *raw[12] = { s->account_id, s->cfg.client, "0", station, "med", last, fid, end, length, elapsed,
		"slacker", s->cfg.partner };
	const char *names[12] = { "aid", "client", "ul", "sid", "quality", "last", "fid", "end", "len", "elapsed",
		"site", "partner" };
	const char *next_open, *next_part, *track_open, *track_end;
	char text[URL_SIZE];
	int i, status = 0, rc = -1;
	memset(track, 0, sizeof *track);
	for (i = 0; i < 12; i++)
		if (url_encode(raw[i], i == 3, values[i], sizeof values[i]))
			goto out;
	for (i = 0; i < 12; i++)
		if (buf_printf(&query, "%s%s=%s", i ? "&" : "", names[i], values[i]))
			goto out;
	if (buf_puts(&query, "&ur=-1&urtime=-1&itt=-1&urend=-1&dstmok=true") ||
	    signed_query(&s->cfg, (const char *)query.data, signature_query, sizeof signature_query) ||
	    buf_printf(&extra, "Authorization: Bearer %s\r\nBBI-AUTHORIZATION: %s\r\nx-scid: %s\r\n"
		       "x-lxl-client-guid: %s\r\nAccept: %s\r\nContent-Type: text/xml; charset=UTF-8\r\n",
		       s->slacker_access, s->ws_token, s->cfg.xscid, s->device_id,
		       /* which forms of a song are asked for: "--formats mp3" asks for MP3 files only */
		       s->mp3_only ? "text/xml,audio/mp3"
				   : "text/xml,audio/mp3,audio/m4a;container=hls;v=2,audio/m4a;container=hls;v=1")) {
		snprintf(s->error, sizeof s->error, "next2: request construction failed");
		goto out;
	}
	{
		char path[16384];
		if (snprintf(path, sizeof path, "/wsv1/session/next2?%s", signature_query) >= (int)sizeof path) {
			snprintf(s->error, sizeof s->error, "next2: request path too large");
			goto out;
		}
		if (https_request("GET", SLACKER_HOST, path, NULL, NULL, (const char *)extra.data, &s->cookies, &reply, &status)) {
			snprintf(s->error, sizeof s->error, "next2: TLS or transport failure");
			goto out;
		}
	}
	log_status("signed session/next2", status);
	if (status != 200) {
		/* a refused session (the helper lives for days): the next request signs in anew. 403 is not that:
		   measured, it comes when a visitor has asked for tracks faster than they can play (after
		   about six, the listener's skips), and a new sign-in of the same visitor does not lift it. */
		if (status == 401)
			s->ready = 0;
		fail_http(s, "signed session/next2", status);
		if (status == 403)
			snprintf(s->error, sizeof s->error, "LiveOne refused the next track (HTTP 403): too many asked for in a short time");
		goto out;
	}
	next_open = strstr((const char *)reply.data, "<NextTrack");
	if (!next_open || xml_attr(next_open, "skips", text, sizeof text)) {
		snprintf(s->error, sizeof s->error, "next2: NextTrack absent");
		goto out;
	}
	track->skips = atoi(text);
	next_part = strstr(next_open, "<Next>");
	track_open = next_part ? strstr(next_part, "<Track") : NULL;
	track_end = track_open ? strstr(track_open, "</Track>") : NULL;
	if (!track_open || !track_end) {
		snprintf(s->error, sizeof s->error, "next2: Track absent");
		goto out;
	}
	if (xml_element(track_open, track_end, "URL", track->url, sizeof track->url) ||
	    xml_attr(track_open, "title", track->title, sizeof track->title) ||
	    xml_attr(track_open, "artist", track->artist, sizeof track->artist) ||
	    xml_attr(track_open, "tid", track->tid, sizeof track->tid) ||
	    xml_attr(track_open, "fid", track->fid, sizeof track->fid) ||
	    xml_attr(track_open, "tlen", text, sizeof text)) {
		snprintf(s->error, sizeof s->error, "next2: required track field absent");
		goto out;
	}
	track->tlen = atoi(text);
	{
		/* what kind of item this is (LiveOne's app reads the same attributes: a track of type "ad" is an
		   advert put into the sequence by the service); names only, no address */
		char type[64], adtype[64], format[64], container[64];
		if (xml_attr(track_open, "type", type, sizeof type)) type[0] = 0;
		if (xml_attr(track_open, "adtype", adtype, sizeof adtype)) adtype[0] = 0;
		if (xml_attr(track_open, "format", format, sizeof format)) format[0] = 0;
		if (xml_attr(track_open, "container", container, sizeof container)) container[0] = 0;
		printf("item: type=%s adtype=%s format=%s container=%s tlen=%d\n", type, adtype, format, container, track->tlen);
		track->mp3 = !strncmp(format, "MP3", 3) && strcmp(container, "HLS") != 0;
		track->advert = !strcmp(type, "ad");
	}
	if (xml_attr(track_open, "upnext", track->upnext, sizeof track->upnext))
		track->upnext[0] = 0;
	if (xml_attr(track_open, "album", track->album, sizeof track->album))
		track->album[0] = 0;
	/* the track's cover: <albumCoverArt path="/isv1/album/..." host="https://i.slkimg.com"/> inside the Track
	   (read from a reply); the picture is host + path + "/300.jpg" (200 image/jpeg, about 26 KB) */
	track->art[0] = track->nextart[0] = 0;
	{
		const char *a = strstr(track_open, "<albumCoverArt");
		char host[128], path[512];
		if (a && a < track_end && !xml_attr(a, "host", host, sizeof host) &&
		    !xml_attr(a, "path", path, sizeof path) && !strncmp(host, "https://", 8) && path[0] == '/')
			snprintf(track->art, sizeof track->art, "%s%s/300.jpg", host, path);
		/* the song after this one (the reply's second track, "on deck", with no audio address): its cover,
		   for the applet to load early */
		a = strstr(track_end, "<albumCoverArt");
		if (a && !xml_attr(a, "host", host, sizeof host) &&
		    !xml_attr(a, "path", path, sizeof path) && !strncmp(host, "https://", 8) && path[0] == '/')
			snprintf(track->nextart, sizeof track->nextart, "%s%s/300.jpg", host, path);
		printf("track cover: %s; next cover: %s\n", track->art[0] ? "present" : "absent",
		       track->nextart[0] ? "present" : "absent");
	}
	if (!track->url[0]) {
		snprintf(s->error, sizeof s->error, "next2: audio URL absent");
		goto out;
	}
	rc = 0;
out:
	buf_free(&query);
	buf_free(&extra);
	buf_free(&reply);
	return rc;
}

/* `how` and `heard` say how the track named by `last` ended, in LiveOne's own app's words (End, Skip,
   ChangeStation, Error) and seconds; empty and negative mean a track played to its end. */
static int get_next(session_t *s, const char *station, const char *last, const char *how, int heard, track_t *out)
{
	char fid[128], end[16], length[24], elapsed[24];
	const char *report_last = last;
	int attempt;
	if (sign_in(s))
		return -1;
	fid[0] = end[0] = length[0] = elapsed[0] = 0;
	if (*last && s->previous.tid[0] && !strcmp(last, s->previous.tid)) {
		if (strcmp(how, "Skip") && strcmp(how, "ChangeStation") && strcmp(how, "Error"))
			how = "End";
		if (heard < 0 || heard > s->previous.tlen)
			heard = s->previous.tlen;
		copy_text(fid, sizeof fid, s->previous.fid, strlen(s->previous.fid));
		copy_text(end, sizeof end, how, strlen(how));
		snprintf(length, sizeof length, "%d", s->previous.tlen);
		snprintf(elapsed, sizeof elapsed, "%d", heard);
		printf("reporting the last track: %s, %d of %d s\n", how, heard, s->previous.tlen);
	} else if (*last) {
		report_last = "";                       /* not the track this helper gave last: nothing to report */
	}
	for (attempt = 0; attempt < 4; attempt++) {
		if (next_reply(s, station, report_last, fid, end, length, elapsed, out)) {
			/* refused on the first reply: sign in anew and ask again, twice at most (a kept visitor's
			   first sign-in by refresh token is itself refused once: see run_server) */
			int ok = 0, tries;
			if (attempt)
				return -1;
			for (tries = 0; tries < 2 && !s->ready && !ok; tries++) {
				if (sign_in(s))
					return -1;
				ok = !next_reply(s, station, report_last, fid, end, length, elapsed, out);
			}
			if (!ok)
				return -1;
		}
		/* A song in plain MP3 is a normal answer (LiveOne's app plays it when no HLS address is given) and
		   the radio plays MP3 files. Throwing them away as "not HLS" would also tell
		   the service nothing was played: measured, 6 of 13 items were MP3 songs, and a visitor
		   who asks for tracks faster than they can play is refused (HTTP 403) after about six. */
		if (out->mp3 && !out->advert && !strncmp(out->url, "https://", 8)) {
			s->previous = *out;
			return 0;
		}
		if (hls_url_shape(out->url)) {
			if (validate_hls(out->url)) {
				snprintf(s->error, sizeof s->error, "HLS playlist validation failed");
				return -1;
			}
			s->previous = *out;
			return 0;
		}
		report_last = out->tid;
		copy_text(fid, sizeof fid, out->fid, strlen(out->fid));
		/* an item this radio cannot play is reported as an error, not as a skip of the listener's */
		copy_text(end, sizeof end, "Error", 5);
		snprintf(length, sizeof length, "%d", out->tlen);
		snprintf(elapsed, sizeof elapsed, "0");
	}
	snprintf(s->error, sizeof s->error, "no fetchable HLS track after four replies");
	return -1;
}

static int json_escape(const char *in, char *out, size_t size)
{
	size_t n = 0;
	for (; *in; in++) {
		unsigned char c = (unsigned char)*in;
		char escaped[8];
		const char *part = NULL;
		if (c == '"' || c == '\\') {
			escaped[0] = '\\';
			escaped[1] = (char)c;
			escaped[2] = 0;
			part = escaped;
		} else if (c == '\n') {
			part = "\\n";
		} else if (c == '\r') {
			part = "\\r";
		} else if (c == '\t') {
			part = "\\t";
		} else if (c < 32) {
			snprintf(escaped, sizeof escaped, "\\u%04x", c);
			part = escaped;
		}
		if (part) {
			size_t len = strlen(part);
			if (n + len + 1 > size)
				return -1;
			memcpy(out + n, part, len);
			n += len;
		} else {
			if (n + 2 > size)
				return -1;
			out[n++] = (char)c;
		}
	}
	out[n] = 0;
	return 0;
}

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

/* Signing in with an account, as LiveOne's own app does: the name
   and password go to the account service's "login" address (read from the service's directory),
   which answers with an account id and a login token; from there the chain is the visitor's own (bootstrap,
   from its label grant). Neither the name nor the password is logged or kept; what is kept is the refresh
   token, in the account's own file. A refusal leaves the radio as the visitor it was. */
static int account_signin(session_t *s, const char *user, const char *pass)
{
	buf_t reply = { 0 }, extra = { 0 }, body = { 0 };
	static char euser[1024], epass[1024];
	char account[64], login[256], message[160];
	int status = 0, rc = -1;
	if (!s->account_path[0]) {
		snprintf(s->error, sizeof s->error, "sign-in: the helper was started without a state file");
		return -1;
	}
	if (json_escape(user, euser, sizeof euser) || json_escape(pass, epass, sizeof epass) ||
	    buf_printf(&body, "{\"username\":\"%s\",\"password\":\"%s\"}", euser, epass) ||
	    buf_printf(&extra, "x-scid: %s\r\nx-lxl-client-guid: %s\r\n", s->cfg.xscid, s->device_id)) {
		snprintf(s->error, sizeof s->error, "sign-in: request construction failed");
		goto out;
	}
	if (https_request("POST", SAPI_HOST, "/slacker-account-service/login", "application/json",
			  (const char *)body.data, (const char *)extra.data, &s->cookies, &reply, &status)) {
		snprintf(s->error, sizeof s->error, "sign-in: TLS or transport failure");
		goto out;
	}
	log_status("account login", status);
	account[0] = login[0] = message[0] = 0;
	if (reply.data) {
		if (json_value((const char *)reply.data, "errorMessage", message, sizeof message))
			message[0] = 0;
		if (json_value((const char *)reply.data, "accountId", account, sizeof account))
			account[0] = 0;
		if (json_value((const char *)reply.data, "loginToken", login, sizeof login))
			login[0] = 0;
	}
	if (status != 200 || !account[0] || !login[0]) {
		if (message[0] && strcmp(message, "success"))
			snprintf(s->error, sizeof s->error, "LiveOne: %s", message);
		else
			snprintf(s->error, sizeof s->error, "LiveOne refused the sign-in (HTTP %d)", status);
		goto out;
	}
	copy_text(s->account_id, sizeof s->account_id, account, strlen(account));
	copy_text(s->login_token, sizeof s->login_token, login, strlen(login));
	copy_text(s->state_path, sizeof s->state_path, s->account_path, strlen(s->account_path));
	s->signed_in = 1;
	s->resume = 0;
	s->direct = 1;
	s->ready = 0;
	s->refresh_token[0] = 0;
	memset(&s->previous, 0, sizeof s->previous);
	rc = bootstrap(s);
	s->direct = 0;
	if (rc) {
		char kept[sizeof s->error];
		copy_text(kept, sizeof kept, s->error, strlen(s->error));
		account_drop(s);                        /* the visitor again; the next request signs it in */
		s->ready = 0;
		copy_text(s->error, sizeof s->error, kept, strlen(kept));
	} else
		printf("account: signed in\n");
out:
	memset(euser, 0, sizeof euser);
	memset(epass, 0, sizeof epass);
	memset(login, 0, sizeof login);
	if (body.data)
		memset(body.data, 0, strlen((const char *)body.data));
	buf_free(&reply);
	buf_free(&extra);
	buf_free(&body);
	fflush(stdout);
	return rc;
}

static void account_signout(session_t *s)
{
	int kept;
	if (!s->signed_in)
		return;
	account_drop(s);
	s->ready = 0;
	memset(&s->previous, 0, sizeof s->previous);
	printf("account: signed out; the visitor again\n");
	kept = s->resume;
	if (!bootstrap(s) && kept) {
		s->ready = 0;                           /* a kept visitor signs in twice (see run_server) */
		bootstrap(s);
	}
	fflush(stdout);
}

/* The name and password for a sign-in are left by the applet in a file in memory (/tmp), two lines, and taken
   from there: so that neither is part of a request line, which the radio's interface may log. The file is
   removed as soon as it is read. */
static char g_signin_file[512] = "/tmp/lorelay.signin";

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

static void serve_client(mbedtls_net_context *client, session_t *session)
{
	char request[8192], target[4096], station[128], last[128], body[40000];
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
	/* /account says whether an account is signed in; /signin and /signout change that and answer the same way */
	if (!strcmp(target, "/account") || !strcmp(target, "/signin") || !strcmp(target, "/signout")) {
		if (!strcmp(target, "/signin")) {
			static char user[512], pass[512];
			int bad = read_signin_file(user, sizeof user, pass, sizeof pass);
			if (!bad)
				bad = account_signin(session, user, pass) ? 2 : 0;
			memset(user, 0, sizeof user);
			memset(pass, 0, sizeof pass);
			if (bad == 2) {
				char escaped[512];
				if (json_escape(session->error, escaped, sizeof escaped))
					escaped[0] = 0;
				snprintf(body, sizeof body, "{\"error\":\"%s\"}", escaped);
				send_json(client, 502, body);
				return;
			}
			if (bad) {
				send_json(client, 400, "{\"error\":\"nothing to sign in with\"}");
				return;
			}
		} else if (!strcmp(target, "/signout"))
			account_signout(session);
		snprintf(body, sizeof body, "{\"signedIn\":%s,\"tier\":\"%s\"}",
			 session->signed_in ? "true" : "false", session->tier);
		send_json(client, 200, body);
		return;
	}
	if (strncmp(target, "/next", 5) || (target[5] && target[5] != '?')) {
		send_json(client, 404, "{\"error\":\"not found\"}");
		return;
	}
	if (query_value(target, "sid", station, sizeof station) ||
	    !strstr(station, "stations/") || strcmp(station, "stations/") == 0) {
		send_json(client, 400, "{\"error\":\"invalid station id\"}");
		return;
	}
	if (query_value(target, "last", last, sizeof last))
		last[0] = 0;
	{
		track_t track;
		char how[32], heard[24];
		if (query_value(target, "end", how, sizeof how))
			how[0] = 0;
		if (query_value(target, "elapsed", heard, sizeof heard))
			heard[0] = 0;
		if (get_next(session, station, last, how, heard[0] ? atoi(heard) : -1, &track)) {
			char error[512], escaped[512];
			snprintf(error, sizeof error, "%s", session->error);
			if (json_escape(error, escaped, sizeof escaped))
				escaped[0] = 0;
			snprintf(body, sizeof body, "{\"error\":\"%s\"}", escaped);
			send_json(client, 502, body);
			return;
		}
		{
			char url[URL_SIZE * 2], title[TEXT * 2], artist[TEXT * 2], upnext[TEXT * 2];
			char album[TEXT * 2], art[2048], nextart[2048], tid[300];
			if (json_escape(track.tid, tid, sizeof tid) || json_escape(track.url, url, sizeof url) || json_escape(track.title, title, sizeof title) ||
			    json_escape(track.artist, artist, sizeof artist) || json_escape(track.upnext, upnext, sizeof upnext) ||
			    json_escape(track.album, album, sizeof album) || json_escape(track.art, art, sizeof art) ||
			    json_escape(track.nextart, nextart, sizeof nextart) ||
			    snprintf(body, sizeof body, "{\"url\":\"%s\",\"title\":\"%s\",\"artist\":\"%s\","
				     "\"tlen\":%d,\"skips\":%d,\"upnext\":\"%s\",\"album\":\"%s\",\"art\":\"%s\",\"nextart\":\"%s\","
				     "\"tid\":\"%s\",\"codec\":\"%s\",\"hls\":%s}",
				     url, title, artist, track.tlen, track.skips, upnext, album, art, nextart, tid,
				     track.mp3 ? "mp3" : "aac", track.mp3 ? "false" : "true") >= (int)sizeof body) {
				send_json(client, 502, "{\"error\":\"JSON response too large\"}");
				return;
			}
		}
		send_json(client, 200, body);
	}
}

/* A sign-in that fails with kept script values reads the script again (at most once an hour, so a
   network outage does not fetch it over and over) and tries once more */
static int sign_in(session_t *s)
{
	if (!bootstrap(s))
		return 0;
	if (!s->cfg_kept || (s->cfg_tried && time(NULL) - s->cfg_tried < 3600))
		return -1;
	s->cfg_tried = time(NULL);
	printf("sign-in failed with the kept script values; reading the script again\n");
	if (config_fetch(&s->cfg, s->config_path))
		return -1;
	s->cfg_kept = 0;
	s->ready = 0;
	return bootstrap(s);
}

/* Songs are asked for as MP3 files only, unless "--formats all" is given. Measured: asked for MP3 alone,
   LiveOne gave MP3 for six songs of six; on the radio two MP3 songs played to their end,
   while every song that came as HLS lost about 2 s of its end (210.8 of 213 s played); and an MP3 song needs no
   playlists fetched and checked before it is handed over. */
static int g_mp3_only = 1;

static int run_server(const char *ca_file, const char *port, const char *state_file)
{
	session_t session;
	mbedtls_net_context listener;
	int rc, kept = 0;
	memset(&session, 0, sizeof session);
	session.mp3_only = g_mp3_only;
	if (tls_setup(ca_file)) {
		printf("TLS setup failed\n");
		return 2;
	}
	if (state_file && *state_file)
		snprintf(session.config_path, sizeof session.config_path, "%s.config", state_file);
	if (config_read(session.config_path, &session.cfg) == 0) {
		session.cfg_kept = 1;
		printf("script values: read from the kept file (version %s)\n", session.cfg.version);
	} else if (config_fetch(&session.cfg, session.config_path)) {
		printf("public script recovery failed\n");
		return 1;
	}
	if (make_device_id(&session)) {
		printf("device id generation failed\n");
		return 1;
	}
	if (state_file && *state_file) {
		copy_text(session.visitor_path, sizeof session.visitor_path, state_file, strlen(state_file));
		snprintf(session.account_path, sizeof session.account_path, "%s.account", state_file);
		/* an account that was signed in comes first; with none, or one that cannot be read, the visitor */
		copy_text(session.state_path, sizeof session.state_path, session.account_path, strlen(session.account_path));
		if (state_load(&session) == 0) {
			session.signed_in = 1;
			session.resume = 1;
			printf("account: read\n");
		} else {
			copy_text(session.state_path, sizeof session.state_path, state_file, strlen(state_file));
			session.resume = state_load(&session) == 0;
			printf("kept visitor: %s\n", session.resume ? "read" : "none yet");
		}
		kept = session.resume;
	}
	printf("key recovery: sign=%d oauth=%d account=%d chars; runtime client resolved=yes\n",
	       (int)strlen(session.cfg.sign_key), (int)strlen(session.cfg.oauth_key), (int)strlen(session.cfg.account_key));
	/* Sign in before the port is opened, so that the first /next finds a session and costs one signed call, not
	   the whole chain (measured on the radio: 43 s from a first press to an answer). An open port
	   therefore means "ready"; a failure here is left to the first /next, which tries the chain again. */
	if (sign_in(&session))
		printf("sign-in at start failed; the first request tries again\n");
	else if (kept) {
		/* A kept visitor signs in twice. Measured: after one sign-in by refresh token
		   the first next-track call was refused (HTTP 401) three starts of three, and went through after a
		   second sign-in; with two sign-ins here it went through at once (one start of one). Why is not known. */
		session.ready = 0;
		if (bootstrap(&session))
			printf("second sign-in at start failed; the first request tries again\n");
	}
	fflush(stdout);
	mbedtls_net_init(&listener);
	rc = mbedtls_net_bind(&listener, "127.0.0.1", port, MBEDTLS_NET_PROTO_TCP);
	if (rc) {
		printf("cannot bind loopback port %s\n", port);
		return 2;
	}
	printf("lorelay listening on 127.0.0.1:%s; session values and audio URLs are not logged\n", port);
	fflush(stdout);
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

static int selftest(void)
{
	psa_crypto_init();
	char *decoded = decode_hex("041041041", 9);
	char digest[41], value[256], encoded[256];
	const char *json = "{\"accountId\":123,\"loginToken\":\"dummy\"}";
	const char *xml = "<NextTrack skips=\"6\"><Next><Track title=\"A &amp; B\" artist=\"C\" "
		"tid=\"1\" fid=\"2\" tlen=\"10\" upnext=\"next\"><URL>https://example.invalid/a.m3u8?x=1&amp;y=2</URL>"
		"</Track></Next></NextTrack>";
	int hex_ok = decoded && !strcmp(decoded, "AAA");
	int sha_ok, json_ok, xml_ok, url_ok, shape_ok, playlist_ok;
	free(decoded);
	sha_ok = !sha1_hex("", "abc", digest) && digest[0] == 'a' && digest[1] == '9' && digest[38] == '9' && digest[39] == 'd';
	json_ok = !json_value(json, "accountId", value, sizeof value) && !strcmp(value, "123") &&
		!json_value(json, "loginToken", value, sizeof value) && !strcmp(value, "dummy");
	xml_ok = !xml_attr(strstr(xml, "<Track"), "title", value, sizeof value) && !strcmp(value, "A & B") &&
		!xml_element(strstr(xml, "<Track"), NULL, "URL", value, sizeof value) &&
		!strcmp(value, "https://example.invalid/a.m3u8?x=1&y=2");
	url_ok = !url_encode("stations/1/183", 1, encoded, sizeof encoded) && !strcmp(encoded, "stations/1/183") &&
		!url_encode("a b&c", 0, encoded, sizeof encoded) && !strcmp(encoded, "a%20b%26c");
	shape_ok = hls_url_shape("https://example.invalid/a.m3u8?x=1") && !hls_url_shape("https://example.invalid/a.mp3");
	playlist_ok = playlist_text_ok("#EXTM3U\n#EXT-X-VERSION:3\n#EXT-X-STREAM-INF:CODECS=\"mp4a.40.2\"\na.m3u8\n", 1) &&
		playlist_text_ok("#EXTM3U\n#EXT-X-VERSION:3\na.ts\n", 0) &&
		!playlist_text_ok("#EXTM3U\n#EXT-X-VERSION:3\n#EXT-X-KEY:METHOD=AES-128\na.ts\n", 0);
	printf("selftest: hex=%d sha1=%d json=%d xml=%d url=%d shape=%d playlist=%d\n",
	       hex_ok, sha_ok, json_ok, xml_ok, url_ok, shape_ok, playlist_ok);
	printf("selftest: %s\n", hex_ok && sha_ok && json_ok && xml_ok && url_ok && shape_ok && playlist_ok ? "PASS" : "FAIL");
	return hex_ok && sha_ok && json_ok && xml_ok && url_ok && shape_ok && playlist_ok ? 0 : 1;
}

int main(int argc, char **argv)
{
	const char *ca = NULL, *port = "17891", *state = NULL;
	int serve = 0, i;
	for (i = 1; i < argc; i++) {
		if (!strcmp(argv[i], "--serve"))
			serve = 1;
		else if (!strcmp(argv[i], "--state") && i + 1 < argc)
			state = argv[++i];
		else if (!strcmp(argv[i], "--formats") && i + 1 < argc)
			g_mp3_only = strcmp(argv[++i], "all") != 0;
		else if (!strcmp(argv[i], "--signin-file") && i + 1 < argc) {
			i++;
			copy_text(g_signin_file, sizeof g_signin_file, argv[i], strlen(argv[i]));
		} else if (!strcmp(argv[i], "--ca") && i + 1 < argc)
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
	if (serve && ca)
		return run_server(ca, port, state);
	fprintf(stderr, "usage: lorelay --serve --ca <cacert.pem> [--port 17891] [--state <file of the kept visitor>]\n"
			"       lorelay --selftest\n");
	return 2;
}
