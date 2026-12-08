# Building the AirPlay receiver

`uesr-airplay` is the AirPlay 1 (RAOP) audio receiver that runs on the radio. It is built from the files in `src\`, the
libraop receiver by philippe44 (MIT) with a patch, and Mbed TLS. The script that performs every step below is
`source\build\build_airplay.py` (see `source\build\AIRPLAY.md`); in this file it is called `build.py`.

## Compiler and target

- Compiler: Zig, used as `zig cc` (a Clang C compiler). The build script does not name a Zig version.
- Target: `-target arm-linux-musleabi -mcpu=arm926ej_s` (32-bit ARMv5, soft-float, musl libc, Linux).
- Compile flags: `-Os -ffunction-sections -fdata-sections -D_GNU_SOURCE -std=gnu11 -Wno-deprecated-non-prototype
  -Wno-int-conversion`.
- Link flags: `-static -lpthread -lm -Wl,--gc-sections -s`. The result is one static executable without a symbol table.

## Libraries and sources

| Part | Version | Where it comes from |
| --- | --- | --- |
| Mbed TLS | 3.6.7 | Headers from `<mbedtls>\include`. Linked as the static archive `libmbed.a`, built for the same target with Mbed TLS's default configuration. |
| libraop (receiver) | not versioned | philippe44's libraop repository (MIT). Only its `src` folder is used: `raop_server.c`, `raop_streamer.c`, `alac.c` and the headers. |
| crosstools | not versioned | philippe44's crosstools: `src\cross_log.c`, `cross_util.c`, `cross_thread.c`, `platform.c`, `cross_net.c` and headers. |
| libmdns | not versioned | philippe44's libmdns: `mdnssvc\mdns.c`, `mdnssvc\mdnsd.c`, `mdnssd\mdnssd.c` and the headers under `targets\include`. |
| dmap-parser | not versioned | philippe44's dmap-parser: `dmap_parser.c` and its header. |
| This repository | | `src\main.c`, `src\encoder.c`, `src\encoder.h`, `src\ssl_compat.c`, the OpenSSL shim headers in `src\shiminc\openssl\`, `src\libraop_uesr.patch`, and `armv5_atomics.c` (ARMv5 has no atomic instructions; the file supplies them through the kernel's user-space compare-and-exchange helper). |

The libraop source calls OpenSSL for RSA and AES. `src\ssl_compat.c` implements those nine calls on Mbed TLS, and the
headers in `src\shiminc\openssl\` stand in for `<openssl/...>`; `src\shiminc` is first on the include path so that they
are found before any system header. `src\encoder.c` and `src\encoder.h` replace libcodecs' encoder and offer PCM and WAV
output only.

## Source replacements applied at build time

`build.py` changes libraop and two of the other libraries before compiling. The originals are never edited: each change
is made in a fresh copy under the build folder. A replacement that does not match exactly once (or the stated number of
times) stops the build.

1. `libraop_uesr.patch` is applied with `git apply --ignore-whitespace` to a copy of libraop's `src` folder. It reads
   the playback progress from the phone and logs other parameters the phone sends.
2. `raop_streamer.c`, replacements for audio buffering:
   - With the `:f` latency setting, an empty buffer is filled with silence and the write position moves on, so real
     packets that arrive next lie behind the read position and were dropped as too late. A real packet that lands
     inside the filled stretch now moves the positions back to itself, and after a gap of 8 frames or more, 32 frames
     (about 0.25 s) of silence let the buffer build up again.
   - Frames that are only delayed were asked for again every 150 ms, and the sender's repeats landed on the backlog at
     5 to 6 times the stream's rate; they are now asked for again after 400 ms, at most 40 frames a second.
   - The three RTP sockets request a receive buffer of 786,432 bytes (the kernel doubles it) with `SO_RCVBUFFORCE`,
     because the system limit of 106,496 bytes overflows when the backlog after a stall of the link arrives in one
     burst.
   - Until the clock is acquired, a timing request goes out at every sync packet instead of every fourth: no frame goes
     to the player before a timing reply has come, and a reply slower than 100 ms is thrown away.
   - A frame is stamped as asked for again only when the resend request covered it, since the request limiter can cut
     a request short or refuse it; a gap that reaches the newest frame is asked for; a flag marks an open gap, because
     sequence number 0 can begin one.
3. `raop_server.c`, replacements for the session and the artwork:
   - The advertised metadata types change from `md=0,1,2` to `md=0,2` (text and progress), so the receiver no longer
     advertises artwork, and a cover that a sender sends anyway is dropped unread, since the player application looks
     the cover up itself.
   - A function that ends a session the way TEARDOWN does is added, and it is called when the RTSP connection fails,
     closes, or is displaced by another connection, and when a new ANNOUNCE arrives with a session still open. A phone
     that went away without TEARDOWN was otherwise never cleaned up: the streamer kept feeding silence, the state stayed
     "playing", and the next SETUP created a second streamer whose threads, sockets, ring buffer (about 2.9 MB) and
     2 MB cache were left behind.
   - TCP keep-alive is set on each RTSP connection (first probe after 20 s of silence, three probes 5 s apart), so that
     a phone that went out of range is noticed and the connection is closed.
   - A SETUP that finds a streamer still open ends that streamer first.
   - The thread that searches for the phone's remote is joined only when it was started; TEARDOWN used to join it
     whether or not one had been started.
4. `cross_net.c` (crosstools), in a copy: a request body whose `Content-Type` begins with `image/` is read off the
   socket in pieces of 2 KB and discarded, where `http_parse` allocated `Content-Length + 1` bytes for every body. The
   request is answered as before.
5. `mdnsd.c` (libmdns), in a copy of the `mdnssvc` folder: libmdns sets `IP_MULTICAST_IF` once, from the LAN address, and
   Linux 2.6.26 turns the address into the interface's number at that moment. A Wi-Fi restart creates a new interface
   with a new number, so multicast answers and announcements went to the vanished interface. The replacement stores
   the LAN address and sets `IP_MULTICAST_IF` again from it before every multicast send. `src\main.c` joins the
   multicast group again for the receive side.

## Commands

Folders used below: `<src>` is this repository's `src` folder, `<mbedtls>` is the Mbed TLS 3.6.7 source folder,
`<libmbed>` is the folder holding `libmbed.a`, `<libraop>` is libraop's `src` folder, `<deps>` holds the fetched
`crosstools`, `libmdns` and `dmap-parser` folders, `<work>` is an empty build folder, and `<atomics>` is the folder
with `armv5_atomics.c`.

1. Copy libraop's `src` folder and apply the patch (the copy must be a new folder each time):

       copy <libraop> to <work>\libraop_patched
       git -C <work>\libraop_patched apply --ignore-whitespace <src>\libraop_uesr.patch

2. Apply the replacements of the previous section to `<work>\libraop_patched\raop_streamer.c` and
   `raop_server.c`, to a copy of `<deps>\crosstools\src\cross_net.c` in `<work>\crosstools_patched`, and to a copy of
   `<deps>\libmdns\mdnssvc` in `<work>\mdnssvc_patched` (file `mdnsd.c`). `build.py` does this step; it holds each
   replacement as an old text, a new text and the number of expected matches.

3. Compile every source to an object file, one command each, with the same flags (`-o` is the object, the last
   argument the source):

       zig cc -c -target arm-linux-musleabi -mcpu=arm926ej_s -Os -ffunction-sections -fdata-sections -D_GNU_SOURCE
           -std=gnu11 -Wno-deprecated-non-prototype -Wno-int-conversion
           -I <src>\shiminc -I <src> -I <work>\libraop_patched -I <deps>\crosstools\src
           -I <deps>\libmdns\targets\include -I <deps>\libmdns\targets\include\mdnssvc
           -I <deps>\libmdns\targets\include\mdnssd -I <deps>\dmap-parser -I <mbedtls>\include
           -o <work>\obj\<name>.o <source>

   The sixteen sources:

       <src>\main.c
       <src>\encoder.c
       <src>\ssl_compat.c
       <atomics>\armv5_atomics.c
       <work>\libraop_patched\raop_server.c
       <work>\libraop_patched\raop_streamer.c
       <work>\libraop_patched\alac.c
       <work>\crosstools_patched\cross_net.c
       <deps>\crosstools\src\cross_log.c
       <deps>\crosstools\src\cross_util.c
       <deps>\crosstools\src\cross_thread.c
       <deps>\crosstools\src\platform.c
       <work>\mdnssvc_patched\mdns.c
       <work>\mdnssvc_patched\mdnsd.c
       <deps>\libmdns\mdnssd\mdnssd.c
       <deps>\dmap-parser\dmap_parser.c

4. Link the objects with Mbed TLS into one static executable:

       zig cc -target arm-linux-musleabi -mcpu=arm926ej_s -o <work>\uesr-airplay <work>\obj\*.o <libmbed>\libmbed.a
           -static -lpthread -lm -Wl,--gc-sections -s

Zig keeps its caches in the folders named by `ZIG_LOCAL_CACHE_DIR` and `ZIG_GLOBAL_CACHE_DIR`; `build.py` sets both to
folders under the build folder.

## Running

    uesr-airplay [name] [codec pcm|wav] [iface]

`name` is the AirPlay name the radio advertises (default `UE Smart Radio`), `codec` the stream format (default `wav`),
and `iface` the network interface to use. The environment variable `AP_LATENCY` (`<rtp-hold-ms>:<startup-silence-ms>[:f]`,
default `5000:5500:f`) and `AP_LOG` (`error`, `warn`, `info`, `debug`, `sdebug`) change the buffering and the log level
without a rebuild.
