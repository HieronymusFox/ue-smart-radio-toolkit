/* rsa.h - minimal OpenSSL RSA shim, backed by mbedTLS in ssl_compat.c */
#pragma once

#define RSA_PKCS1_PADDING      1
#define RSA_PKCS1_OAEP_PADDING 4

typedef struct rsa_st RSA;

int  RSA_size(RSA* rsa);
void RSA_free(RSA* rsa);
int  RSA_private_decrypt(int flen, const unsigned char* from, unsigned char* to, RSA* rsa, int padding);
int  RSA_private_encrypt(int flen, const unsigned char* from, unsigned char* to, RSA* rsa, int padding);
