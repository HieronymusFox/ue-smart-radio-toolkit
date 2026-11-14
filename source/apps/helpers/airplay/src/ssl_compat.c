/*
 * ssl_compat.c - the nine OpenSSL symbols the libraop receiver uses (RSA + AES), implemented on mbedTLS,
 * so the reference clone links against mbedTLS (already built static for the radio) instead of OpenSSL.
 *   RSA: BIO_new_mem_buf, BIO_free, PEM_read_bio_RSAPrivateKey, RSA_size, RSA_private_decrypt (OAEP-SHA1),
 *        RSA_private_encrypt (PKCS#1 type-1, the Apple-Challenge signature), RSA_free.
 *   AES: AES_set_decrypt_key, AES_set_encrypt_key, AES_cbc_encrypt (AES-128-CBC, iv updated in place).
 */
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>

#include <mbedtls/pk.h>
#include <mbedtls/rsa.h>
#include <mbedtls/aes.h>

#include "openssl/bio.h"
#include "openssl/rsa.h"
#include "openssl/pem.h"
#include "openssl/aes.h"

struct rsa_st {
	mbedtls_pk_context pk;   /* owns the parsed key */
	mbedtls_rsa_context* rsa;
};

/* mbedTLS f_rng backed by /dev/urandom: the radio's 2.6.26 kernel has no getrandom(), so the
   entropy module's syscall path is avoided entirely. Used for RSA blinding only (no key material). */
static int urandom_rng(void* ctx, unsigned char* out, size_t len) {
	(void) ctx;
	int fd = open("/dev/urandom", O_RDONLY);
	if (fd < 0) return -1;
	size_t n = 0;
	while (n < len) {
		ssize_t r = read(fd, out + n, len - n);
		if (r <= 0) { close(fd); return -1; }
		n += (size_t) r;
	}
	close(fd);
	return 0;
}

/* ---- BIO (memory buffer only) ---- */
BIO* BIO_new_mem_buf(const void* buf, int len) {
	BIO* b = calloc(1, sizeof(BIO));
	if (!b) return NULL;
	b->data = (const unsigned char*) buf;
	b->len = (len < 0) ? strlen((const char*) buf) : (size_t) len;
	return b;
}

void BIO_free(BIO* b) { free(b); }

/* ---- RSA ---- */
RSA* PEM_read_bio_RSAPrivateKey(BIO* bp, RSA** x, void* cb, void* u) {
	(void) x; (void) cb; (void) u;
	if (!bp) return NULL;
	RSA* r = calloc(1, sizeof(struct rsa_st));
	if (!r) return NULL;
	mbedtls_pk_init(&r->pk);
	/* mbedtls wants the PEM length including the terminating NUL */
	if (mbedtls_pk_parse_key(&r->pk, bp->data, bp->len + 1, NULL, 0,
	                         urandom_rng, NULL) != 0 ||
	    !mbedtls_pk_can_do(&r->pk, MBEDTLS_PK_RSA)) {
		mbedtls_pk_free(&r->pk);
		free(r);
		return NULL;
	}
	r->rsa = mbedtls_pk_rsa(r->pk);
	return r;
}

int RSA_size(RSA* rsa) {
	return rsa ? (int) mbedtls_rsa_get_len(rsa->rsa) : 0;
}

void RSA_free(RSA* rsa) {
	if (!rsa) return;
	mbedtls_pk_free(&rsa->pk);
	free(rsa);
}

int RSA_private_decrypt(int flen, const unsigned char* from, unsigned char* to, RSA* rsa, int padding) {
	if (!rsa) return -1;
	if (padding != RSA_PKCS1_OAEP_PADDING) return -1;
	size_t olen = 0;
	size_t k = mbedtls_rsa_get_len(rsa->rsa);
	mbedtls_rsa_set_padding(rsa->rsa, MBEDTLS_RSA_PKCS_V21, MBEDTLS_MD_SHA1);
	if ((size_t) flen != k) return -1;
	int rc = mbedtls_rsa_rsaes_oaep_decrypt(rsa->rsa, urandom_rng, NULL,
	                                        NULL, 0, &olen, from, to, k);
	return rc == 0 ? (int) olen : -1;
}

/* RSA_private_encrypt with RSA_PKCS1_PADDING == private-key op with PKCS#1 type-1 padding (a raw signature) */
int RSA_private_encrypt(int flen, const unsigned char* from, unsigned char* to, RSA* rsa, int padding) {
	if (!rsa) return -1;
	if (padding != RSA_PKCS1_PADDING) return -1;
	size_t k = mbedtls_rsa_get_len(rsa->rsa);
	if ((size_t) flen > k - 11) return -1;
	unsigned char* em = malloc(k);
	if (!em) return -1;
	size_t ps = k - (size_t) flen - 3;   /* 0x00 0x01 PS(0xFF..) 0x00 M */
	em[0] = 0x00;
	em[1] = 0x01;
	memset(em + 2, 0xFF, ps);
	em[2 + ps] = 0x00;
	memcpy(em + 3 + ps, from, flen);
	int rc = mbedtls_rsa_private(rsa->rsa, urandom_rng, NULL, em, to);
	free(em);
	return rc == 0 ? (int) k : -1;
}

/* ---- AES-128-CBC ---- */
int AES_set_decrypt_key(const unsigned char* userKey, const int bits, AES_KEY* key) {
	mbedtls_aes_init(&key->ctx);
	return mbedtls_aes_setkey_dec(&key->ctx, userKey, bits) == 0 ? 0 : -1;
}

int AES_set_encrypt_key(const unsigned char* userKey, const int bits, AES_KEY* key) {
	mbedtls_aes_init(&key->ctx);
	return mbedtls_aes_setkey_enc(&key->ctx, userKey, bits) == 0 ? 0 : -1;
}

void AES_cbc_encrypt(const unsigned char* in, unsigned char* out, size_t length,
                     const AES_KEY* key, unsigned char* ivec, const int enc) {
	mbedtls_aes_crypt_cbc((mbedtls_aes_context*) &key->ctx,
	                      enc == AES_DECRYPT ? MBEDTLS_AES_DECRYPT : MBEDTLS_AES_ENCRYPT,
	                      length, ivec, in, out);
}
