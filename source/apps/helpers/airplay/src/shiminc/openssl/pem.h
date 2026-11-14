/* pem.h - minimal OpenSSL PEM shim; pulls in the BIO and RSA shims like real <openssl/pem.h> */
#pragma once
#include "bio.h"
#include "rsa.h"

/* only the private-key reader raop_server.c uses; cb and u are ignored (no passphrase) */
RSA* PEM_read_bio_RSAPrivateKey(BIO* bp, RSA** x, void* cb, void* u);
