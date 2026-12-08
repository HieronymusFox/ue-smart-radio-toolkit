# Building the Standalone Base native programs

This folder contains the modified source files of Standalone Base (MIT license) and of libjpeg-turbo. The build
replaces the corresponding files of the original source trees with these files and compiles static ARMv5 Linux
programs. Standalone Radio Apps contains `sbwebserver`, `sbproxy` and `svgpngrenderer`, built from the 0.7.0 tree, and
`sbbase`, built from the 0.7.2 tree (the build names it `sbbase072`).

## Replaced Source Folders

| Folder | Replaces files in | Release |
|---|---|---|
| `native\` | `native\` of Standalone Base | tag 0.7.0, commit 0a4b50e |
| `src072\native\` | `native\` of Standalone Base | tag 0.7.2, commit da486b8 |
| `src_libjpeg\src\` | `src\` of libjpeg-turbo | 3.2.0, at the commit the author's `build-image-libs.sh` pins |

`armv5_sync.c`, in the root of this folder, replaces no file. It is added to the `sbproxy` link line.

Staging: copy the author's whole `native` folder to a build folder, then copy each file of the matching folder here
over the file with the same relative path. Do this per program (the 0.7.0 tree for `sbbase`, `sbwebserver`, `sbproxy`
and `svgpngrenderer`; the 0.7.2 tree for `sbbase072`), so that a relative `#include` of a changed header finds the
changed header. `svgpngrenderer` is identical in 0.7.0 and 0.7.2 and is staged from the 0.7.0 tree. Of the files
here, only `native\svgpngrenderer\` is used for it.

The changed files are in the 0.7.0 tree: `native\common\http_trace.h`, `native\sbbase\src\main.c`,
`native\sbproxy\` (`hls.h`, `hls_playlist.c`, `hls_relay.c`, `http_trace_curl.h`, `sbproxy.c`) and
`native\svgpngrenderer\` (`main.c`, `raster.c`, `raster.h`). In the 0.7.2 tree: `src072\native\sbbase\src\main.c` and
`output_queue.c`.

## Compiler and target

- Compiler: Zig, used as `zig cc` (the build script states no Zig version).
- Target: `-target arm-linux-musleabi -mcpu=arm926ej_s` (32-bit ARM, ARMv5, musl libc, static).
- Flags for every program: `-Os -ffunction-sections -fdata-sections -Wl,--gc-sections -s -static -Wno-date-time`
  (`-Wno-date-time` because `system_info.c` prints its build date and time, which Zig treats as an error by default).
- Add `-ffile-prefix-map=<folder>=.` for the staged tree, the author's source folders and the zlib folder, so no local
  path is compiled into a program.
- Every ARM program also links `armv5_atomics.c`, a source file that supplies the ARMv5 atomic builtins. It is not part
  of this folder.
- CMake builds (below) use CMake with Ninja and a toolchain file `<toolchain.cmake>` containing:

      set(CMAKE_SYSTEM_NAME Linux)
      set(CMAKE_SYSTEM_PROCESSOR arm)
      set(CMAKE_C_COMPILER "<zig>" cc -target arm-linux-musleabi -mcpu=arm926ej_s)
      set(CMAKE_AR "<zig-ar>")          # a wrapper that runs: <zig> ar %*
      set(CMAKE_RANLIB "<zig-ranlib>")  # a wrapper that runs: <zig> ranlib %*
      set(CMAKE_EXE_LINKER_FLAGS_INIT "-static")
      set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
      set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
      set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
      set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)

## Libraries

| Library | Version | Used by | Obtained from |
|---|---|---|---|
| wolfSSL | 5.9.4-stable | `sbproxy` (through libcurl) | the author's release, unaltered |
| libcurl | 8.23.0 | `sbproxy` | the author's release, unaltered |
| zlib | 1.3.1 | `sbwebserver` (its `*.c` files except `gz*` are compiled into the program) | the author's release |
| zlib | 1.3.2 | `svgpngrenderer` (through libpng) | the author's release, at the commit pinned by `build-image-libs.sh` |
| libpng | 1.6.59 | `svgpngrenderer` | same |
| libjpeg-turbo | 3.2.0 | `svgpngrenderer` | same; built with the files of `src_libjpeg` in place of the originals |

Place each library's source at `<wolfssl>`, `<curl>`, `<zlib-1.3.1>`, `<zlib-1.3.2>`, `<libpng>` and `<libjpeg-turbo>`.

## Commands, in order

All CMake builds below use `-G Ninja -DCMAKE_MAKE_PROGRAM=<ninja> -DCMAKE_TOOLCHAIN_FILE=<toolchain.cmake>`,
`-DCMAKE_C_FLAGS` as given, and are run as `cmake -S <source> -B <build> ...`, then `cmake --build <build> -j 8`, then
`cmake --install <build>`. Use forward slashes in every path passed to CMake.

### 1. wolfSSL (into `<tls-prefix>`)

Flags: `-Os -ffunction-sections -fdata-sections -Wno-date-time -DWOLFSSL_NO_ASN_STRICT -DSP_INT_BITS=4096
-DWOLFSSL_STATIC_RSA` (wolfSSL 5.9.4 builds with `-Werror` and its version text names the build date).

    cmake -S <wolfssl> -B <build-wolfssl> -G Ninja -DCMAKE_MAKE_PROGRAM=<ninja> -DCMAKE_TOOLCHAIN_FILE=<toolchain.cmake> \
      -DCMAKE_INSTALL_PREFIX=<tls-prefix> -DCMAKE_BUILD_TYPE=MinSizeRel -DBUILD_SHARED_LIBS=OFF \
      -DCMAKE_C_FLAGS="<flags above>" \
      -DWOLFSSL_ALT_CERT_CHAINS=ON -DWOLFSSL_CURL=ON -DWOLFSSL_TLS13=ON -DWOLFSSL_DTLS=OFF \
      -DWOLFSSL_EXAMPLES=OFF -DWOLFSSL_CRYPT_TESTS=OFF \
      -DWOLFSSL_MLKEM=no -DWOLFSSL_PQC_HYBRIDS=no -DWOLFSSL_TLS_NO_MLKEM_STANDALONE=no
    cmake --build <build-wolfssl> -j 8
    cmake --install <build-wolfssl>

Then append this to `<tls-prefix>/include/wolfssl/options.h`, so a program built against the headers uses the same
fixed integer and RSA capacity as `libwolfssl.a`:

    /* Standalone Base: must match libwolfssl.a's fixed integer/RSA capacity. */
    #if defined(SP_INT_BITS) && SP_INT_BITS != 4096
    #error Incompatible wolfSSL integer capacity
    #endif
    #ifndef SP_INT_BITS
    #define SP_INT_BITS 4096
    #endif
    #ifndef WOLFSSL_STATIC_RSA
    #define WOLFSSL_STATIC_RSA
    #endif

### 2. libcurl (into `<tls-prefix>`)

Flags: `-Os -ffunction-sections -fdata-sections -DSIZEOF_LONG_LONG=8 -I<tls-prefix>/include`
(curl's CMake defines `SIZEOF_LONG` but not `SIZEOF_LONG_LONG`, and wolfSSL's `types.h` then refuses its math
settings; 8 is the size on this target).

    cmake -S <curl> -B <build-curl> -G Ninja -DCMAKE_MAKE_PROGRAM=<ninja> -DCMAKE_TOOLCHAIN_FILE=<toolchain.cmake> \
      -DCMAKE_INSTALL_PREFIX=<tls-prefix> -DCMAKE_BUILD_TYPE=MinSizeRel -DBUILD_SHARED_LIBS=OFF \
      -DCMAKE_C_FLAGS="<flags above>" <options below> \
      -DWOLFSSL_INCLUDE_DIR=<tls-prefix>/include -DWOLFSSL_LIBRARY=<tls-prefix>/lib/libwolfssl.a \
      -DWolfSSL_INCLUDE_DIR=<tls-prefix>/include -DWolfSSL_LIBRARY=<tls-prefix>/lib/libwolfssl.a \
      -DCMAKE_PREFIX_PATH=<tls-prefix> -DCMAKE_FIND_ROOT_PATH=<tls-prefix>
    cmake --build <build-curl> -j 8
    cmake --install <build-curl>
    copy <build-curl>/lib/libcurl.a to <tls-prefix>/lib/libcurl.a

The install step installs the headers but not the static library. The copy command installs the library.

Options set `ON`: `CURL_USE_WOLFSSL BUILD_STATIC_LIBS CURL_DISABLE_WEBSOCKETS CURL_DISABLE_IPFS CURL_DISABLE_ALTSVC
CURL_DISABLE_HSTS CURL_DISABLE_LDAP CURL_DISABLE_LDAPS CURL_DISABLE_SOCKETPAIR`, and `CURL_DISABLE_<p>` for `<p>` in
`DICT FILE FTP GOPHER IMAP MQTT POP3 RTSP SMB SMTP TELNET TFTP` (curl 8.23's CMake has no `HTTP_ONLY`).

Options set `OFF`: `CURL_USE_OPENSSL CURL_USE_LIBPSL USE_LIBIDN2 CURL_ZLIB CURL_BROTLI CURL_ZSTD USE_NGHTTP2
USE_NGTCP2 USE_NGHTTP3 CURL_USE_LIBSSH2 CURL_USE_LIBSSH ENABLE_THREADED_RESOLVER ENABLE_ARES BUILD_CURL_EXE
BUILD_LIBCURL_DOCS BUILD_MISC_DOCS ENABLE_CURL_MANUAL BUILD_TESTING BUILD_EXAMPLES CURL_USE_PKGCONFIG CURL_USE_LIBUV
USE_LIBRTMP CURL_USE_GSSAPI ENABLE_UNIX_SOCKETS CURL_ENABLE_EXPORT_TARGET HAVE_EVENTFD`.

The radio's kernel is 2.6.26 and has no `eventfd2` with flags, so libcurl's wake-up handle cannot be created there and
every transfer would end with "Out of memory". `sbproxy` never wakes a transfer from another thread, so the wake-up
is left out (`CURL_DISABLE_SOCKETPAIR=ON`, `HAVE_EVENTFD=OFF`).

### 3. Image libraries (for `svgpngrenderer`)

Flags for each: `-Os -ffunction-sections -fdata-sections -ffile-prefix-map=<project>=.`. `<image-prefix>` receives
zlib and libpng.

    cmake -S <zlib-1.3.2> -B <build-zlib> <common options> -DCMAKE_INSTALL_PREFIX=<image-prefix> \
      -DZLIB_BUILD_SHARED=OFF -DZLIB_BUILD_TESTING=OFF
    cmake -S <libpng> -B <build-png> <common options> -DCMAKE_INSTALL_PREFIX=<image-prefix> \
      -DCMAKE_PREFIX_PATH=<image-prefix> -DCMAKE_FIND_ROOT_PATH=<image-prefix> -DPNG_SHARED=OFF -DPNG_TESTS=OFF \
      -DPNG_TOOLS=OFF -DPNG_ARM_NEON=off -DPNG_LIBCONF_HEADER=<libpng>/scripts/pnglibconf.h.prebuilt

(The awk step of the libpng build runs the compiler as `zig -E` without `cc` and fails. The prebuilt header is the
output of that step for the default settings.) Build and install each as above.

libjpeg-turbo with the changed file: copy `<libjpeg-turbo>` to `<jpeg-custom-src>`, copy `src_libjpeg\src\jdcoefct.c`
over `<jpeg-custom-src>\src\jdcoefct.c`, then:

    cmake -S <jpeg-custom-src> -B <build-jpeg> <common options> -DCMAKE_BUILD_TYPE=MinSizeRel \
      -DENABLE_SHARED=OFF -DWITH_TURBOJPEG=OFF -DWITH_SIMD=OFF
    cmake --build <build-jpeg> -j 8 --target jpeg-static

Collect in `<jpeg-prefix>`: `lib/libjpeg.a` and `include/jconfig.h` from `<build-jpeg>`, and `jpeglib.h`,
`jmorecfg.h` and `jerror.h` from `<jpeg-custom-src>/src`. `<common options>` is
`-G Ninja -DCMAKE_MAKE_PROGRAM=<ninja> -DCMAKE_TOOLCHAIN_FILE=<toolchain.cmake> -DCMAKE_C_FLAGS="<flags above>"`.

### 4. Programs

Stage the tree (see above), then compile with the compiler line below, where `<tree>` is the staged tree.

    <zig> cc -target arm-linux-musleabi -mcpu=arm926ej_s -Os -ffunction-sections -fdata-sections -Wl,--gc-sections \
      -s -static -Wno-date-time -ffile-prefix-map=<tree>=. <defines> <includes> -o <program> <sources> <extra> \
      <armv5_atomics.c> <link>

| Program | Tree | Sources (under `<tree>\native\`) | Defines | Includes | Extra | Link |
|---|---|---|---|---|---|---|
| `sbbase` | 0.7.0 | `sbbase\src\` `main protocol nowplaying alarms sleep` | `_POSIX_C_SOURCE=200809L` | `sbbase\include` | | |
| `sbwebserver` | 0.7.0 | `sbwebserver\src\` `main http_server auth system_info settings applets repository catalog_sync radio_stations remote remote_framebuffer logs monitor image_render firmware firmware_image backup`, `sbbase\src\alarms.c`, `sbbase\src\nowplaying.c`, `sbwebserver\third_party\mongoose.c` | `_GNU_SOURCE _POSIX_C_SOURCE=200809L MG_ENABLE_EPOLL=0 MG_ENABLE_POLL=1 MG_ENABLE_DIRLIST=0 MG_ENABLE_SSI=0` | `sbwebserver\src`, `sbwebserver\third_party`, `sbbase\include`, `<zlib-1.3.1>` | `<zlib-1.3.1>\*.c` except `gz*` | `-lpthread` |
| `sbproxy` | 0.7.0 | `sbproxy\` `sbproxy hls_playlist hls_audio hls_relay hls_id3 hls_metadata` | `_GNU_SOURCE CURL_STATICLIB` | `<tls-prefix>/include` | `<tls-prefix>/lib/libcurl.a`, `<tls-prefix>/lib/libwolfssl.a`, `armv5_sync.c` | `-lpthread` |
| `sbbase072` | 0.7.2 | `sbbase\src\` `main ownership_bridge protocol nowplaying alarms sleep output_queue slim_controller lms_command`, `sblifecycle\tinysc.c`, `common\music_resource_ipc.c`, `common\music_contracts.c` | `_POSIX_C_SOURCE=200809L` | `sbbase\include` | | `-lpthread` |
| `svgpngrenderer` | 0.7.0 | `svgpngrenderer\main.c`, `svgpngrenderer\raster.c` | | `svgpngrenderer\third_party`, `<jpeg-prefix>/include`, `<image-prefix>/include` | `<image-prefix>/lib/libpng16.a`, `<jpeg-prefix>/lib/libjpeg.a`, `<image-prefix>/lib/libz.a` | `-lm` |

`svgpngrenderer` is also compiled with `-std=c99 -Wall -Wextra`. The `sbbase072` source list is that of the author's
`scripts/build-arm.sh` and its define is that of the author's `CMakeLists.txt`; the `svgpngrenderer` source list and
warnings are those of the author's `scripts/build-image-arm.sh`.

For a program built on a PC that runs Linux (x86_64), replace the target with `-target x86_64-linux-musl`, drop
`armv5_atomics.c`, and build the image libraries with a toolchain file whose compiler is
`zig cc -target x86_64-linux-musl`.
