/* bio.h - minimal OpenSSL BIO shim (memory buffer only), backed by our ssl_compat.c */
#pragma once
#include <stddef.h>

typedef struct bio_st {
	const unsigned char* data;
	size_t len;
} BIO;

BIO* BIO_new_mem_buf(const void* buf, int len);
void BIO_free(BIO* b);
