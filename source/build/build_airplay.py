# build_airplay.py: builds the AirPlay receiver uesr-airplay (ARMv5, musl, static) from this repository and its public dependencies, and compares it with the released file.
"""
    python build_airplay.py --work <folder> [--local <folder>]... [--git <name>=<folder>]... [--zig <zig executable>]

Steps:
  1. The dependencies of deps_airplay.json are placed under <work>/deps: Mbed TLS 3.6.7 (the release archive) and
     philippe44's libraop, crosstools, libmdns (with its mdnssd and mdnssvc submodules) and dmap-parser.
  2. Mbed TLS's library folder is compiled with its default configuration into <work>/lib/libmbed.a.
  3. libraop's src folder is copied to <work>/gen/libraop_patched and src/libraop_uesr.patch is applied to it with
     "git apply --ignore-whitespace"; then the text replacements below are made in raop_streamer.c and raop_server.c,
     in a copy of crosstools' cross_net.c and in a copy of libmdns' mdnssvc folder. A replacement that does not match
     the stated number of times stops the build.
  4. Sixteen sources are compiled and linked with libmbed.a into <work>/out/uesr-airplay, which is compared with
     expected.sha256.

git is needed for the dependencies and for applying the patch. libcodecs, a submodule of libraop, is not used:
src/encoder.c and src/encoder.h replace its encoder.
"""
import concurrent.futures
import os
import shutil

import common

TARGET = ["-target", "arm-linux-musleabi", "-mcpu=arm926ej_s"]
MBED_FLAGS = ["-Os", "-ffunction-sections", "-fdata-sections"]
COMMON = ["-Os", "-ffunction-sections", "-fdata-sections", "-D_GNU_SOURCE", "-std=gnu11",
          "-Wno-deprecated-non-prototype", "-Wno-int-conversion"]
LINK = ["-static", "-lpthread", "-lm", "-Wl,--gc-sections", "-s"]

# raop_streamer.c: (old text, new text); each old text must match exactly once, in this order.
STREAMER_FIX = [
    # With the ":f" latency setting an empty buffer is filled with silence and the write position moves on; a real packet
    # that lands inside the filled stretch takes the positions back to itself, and after a gap of 8 frames or more,
    # 32 frames of silence let the buffer build up again.
    ("\tbool http_fill;", "\tunsigned uesr_filled;   // frames of filler sent since the last real frame\n\tbool http_fill;"),
    ("ctx->filled_frames++;", "ctx->filled_frames++;\n\t\tctx->uesr_filled++;"),
    ("\t\t*bytes = curframe->len;\n\t\tcurframe->ready = 0;", "\t\t*bytes = curframe->len;\n\t\tcurframe->ready = 0;\n\t\tctx->uesr_filled = 0;"),
    ("ctx->resent_frames = ctx->silent_frames = 0;", "ctx->resent_frames = ctx->silent_frames = 0;\n\t\tctx->uesr_filled = 0;"),
    ("\t} else {\n\t\tif (abuf->missed) LOG_INFO",
     "\t} else if (ctx->state == RTP_PLAY && ctx->uesr_filled && (seq_t) (ctx->ab_read - seqno) <= ctx->uesr_filled) {\n"
     "\t\tLOG_INFO(\"[%p]: real audio back after %u filled frames, seqno:%hu (W:%hu R:%hu)\", ctx, ctx->uesr_filled, seqno, ctx->ab_write, ctx->ab_read);\n"
     "\t\tctx->silence_count = ctx->uesr_filled >= 8 ? 32 : 0;\n\t\tctx->ab_read = seqno;\n\t\tctx->ab_write = seqno;\n\t\tctx->uesr_filled = 0;\n"
     "\t} else {\n\t\tif (abuf->missed) LOG_INFO"),
    # Frames that are only delayed are asked for again after 400 ms in place of 150 ms, at most 40 frames a second.
    ("#define RESEND_TO\t150", "#define RESEND_TO\t400"),
    ("\tunsigned uesr_filled;   // frames of filler sent since the last real frame\n",
     "\tunsigned uesr_filled;   // frames of filler sent since the last real frame\n\tuint32_t uesr_resend_time;\n\tint uesr_resend_tokens;\n"),
    ("\tif (seq_order(last, first) || last - first > BUFFER_FRAMES / 2) return false;\n",
     "\tif (seq_order(last, first) || last - first > BUFFER_FRAMES / 2) return false;\n\n"
     "\tuint32_t uesr_now = gettime_ms(), uesr_elapsed = uesr_now - ctx->uesr_resend_time;\n"
     "\tif (uesr_elapsed >= 25) {\n"
     "\t\tctx->uesr_resend_tokens = uesr_elapsed >= 64 * 25 ? 64 : min(64, ctx->uesr_resend_tokens + (int) (uesr_elapsed / 25));\n"
     "\t\tctx->uesr_resend_time = uesr_now;\n\t}\n"
     "\tif (ctx->uesr_resend_tokens <= 0) return false;\n"
     "\tif ((int) ((seq_t) (last - first)) + 1 > ctx->uesr_resend_tokens) last = first + ctx->uesr_resend_tokens - 1;\n"
     "\tctx->uesr_resend_tokens -= (int) ((seq_t) (last - first)) + 1;\n"),
    # The three RTP sockets ask for a receive buffer of 786,432 bytes (the kernel doubles it) with SO_RCVBUFFORCE (33),
    # which is not bound by the system limit.
    ("\t\t\tctx->rtp_sockets[i].sock = bind_socket(ctx->host, &ctx->rtp_sockets[i].lport, SOCK_DGRAM);\n",
     "\t\t\tctx->rtp_sockets[i].sock = bind_socket(ctx->host, &ctx->rtp_sockets[i].lport, SOCK_DGRAM);\n"
     "\t\t\tif (ctx->rtp_sockets[i].sock > 0) {\n"
     "\t\t\t\tint uesr_rcvbuf = 786432, uesr_got = 0;\n\t\t\t\tsocklen_t uesr_len = sizeof(uesr_got);\n"
     "\t\t\t\tif (setsockopt(ctx->rtp_sockets[i].sock, SOL_SOCKET, 33, &uesr_rcvbuf, sizeof(uesr_rcvbuf)) < 0)\n"
     "\t\t\t\t\tsetsockopt(ctx->rtp_sockets[i].sock, SOL_SOCKET, SO_RCVBUF, &uesr_rcvbuf, sizeof(uesr_rcvbuf));\n"
     "\t\t\t\tgetsockopt(ctx->rtp_sockets[i].sock, SOL_SOCKET, SO_RCVBUF, &uesr_got, &uesr_len);\n"
     "\t\t\t\tLOG_INFO(\"[%p]: RTP socket %d receive buffer %d bytes\", ctx, i, uesr_got);\n\t\t\t}\n"),
    # Until the clock is acquired a timing request goes out at every sync packet.
    ("if (!count--) {", "if (!count-- || !(ctx->synchro.status & NTP_SYNC)) {"),
    # A frame is stamped as asked for again only when the resend request covered it; a gap that reaches the newest frame
    # is asked for; a flag, not the value 0, says that a gap is open.
    ("\tint uesr_resend_tokens;\n", "\tint uesr_resend_tokens;\n\tseq_t uesr_resend_last;   // the last frame the newest resend request asked for\n"),
    ("\tctx->uesr_resend_tokens -= (int) ((seq_t) (last - first)) + 1;\n",
     "\tctx->uesr_resend_tokens -= (int) ((seq_t) (last - first)) + 1;\n\tctx->uesr_resend_last = last;\n"),
    ("ctx->audio_buffer[BUFIDX(i)].last_resend = now;",
     "if (!seq_order(ctx->uesr_resend_last, i)) ctx->audio_buffer[BUFIDX(i)].last_resend = now;"),
    ("static short *_buffer_get_frame(raopst_t *ctx, size_t *bytes) {",
     "// asks for the frames first..last again and stamps the ones the request covered\n"
     "static bool uesr_ask(raopst_t *ctx, seq_t first, seq_t last, uint32_t now) {\n"
     "\tif (!rtp_request_resend(ctx, first, last)) return false;\n"
     "\tfor (seq_t n = first; !seq_order(ctx->uesr_resend_last, n); n++) ctx->audio_buffer[BUFIDX(n)].last_resend = now;\n"
     "\treturn true;\n}\n\n"
     "static short *_buffer_get_frame(raopst_t *ctx, size_t *bytes) {"),
    ("\tfor (int step = max(buf_fill / 64, 1), i = 0, first = 0; seq_order(ctx->ab_read + i, ctx->ab_write); i += step) {\n"
     "\t\tabuf_t* frame = ctx->audio_buffer + BUFIDX(ctx->ab_read + i);\n\n"
     "\t\t// stop when we reach a ready frame or a recent pending resend\n"
     "\t\tif (first && (frame->ready || now - frame->last_resend <= RESEND_TO)) {\n"
     "\t\t\tif (!rtp_request_resend(ctx, first, ctx->ab_read + i - 1)) break;\n"
     "\t\t\tfirst = 0;\n"
     "\t\t\ti += step - 1;\n"
     "\t\t} else if (!frame->ready && now - frame->last_resend > RESEND_TO) {\n"
     "\t\t\tif (!first) first = ctx->ab_read + i;\n"
     "\t\t\tframe->last_resend = now;\n"
     "\t\t}\n"
     "\t}\n",
     "\tbool uesr_gap = false, uesr_refused = false;\n"
     "\tseq_t uesr_first = 0;\n"
     "\tfor (int step = max(buf_fill / 64, 1), i = 0; seq_order(ctx->ab_read + i, ctx->ab_write); i += step) {\n"
     "\t\tabuf_t* frame = ctx->audio_buffer + BUFIDX(ctx->ab_read + i);\n\n"
     "\t\t// stop when we reach a ready frame or a recent pending resend\n"
     "\t\tif (uesr_gap && (frame->ready || now - frame->last_resend <= RESEND_TO)) {\n"
     "\t\t\tuesr_gap = false;\n"
     "\t\t\tif (!uesr_ask(ctx, uesr_first, ctx->ab_read + i - 1, now)) { uesr_refused = true; break; }\n"
     "\t\t\ti += step - 1;\n"
     "\t\t} else if (!frame->ready && now - frame->last_resend > RESEND_TO) {\n"
     "\t\t\tif (!uesr_gap) { uesr_gap = true; uesr_first = ctx->ab_read + i; }\n"
     "\t\t}\n"
     "\t}\n"
     "\t// a gap that reaches the newest frame\n"
     "\tif (uesr_gap && !uesr_refused) uesr_ask(ctx, uesr_first, ctx->ab_write - 1, now);\n"),
]

# raop_server.c: (old text, new text, number of matches).
SERVER_FIX = [
    # Artwork is not advertised (md: 0 text, 1 artwork, 2 progress), and a cover sent anyway is dropped unread.
    ('"md=0,1,2"', '"md=0,2"', 2),
    ("uesr_cover_submit(ctx, (const uint8_t*) body, len);", 'LOG_INFO("[%p]: cover of %d bytes declined", ctx, len);', 1),
    # A session is ended as TEARDOWN does when its connection fails, closes or is displaced, and when an ANNOUNCE comes
    # with a session still open; TCP keep-alive notices a phone that went out of range; a SETUP with a streamer still
    # open ends that streamer first; the search thread is joined only when it was started.
    ("static void *rtsp_thread(void *arg) {",
     "// ends the session as TEARDOWN does; nothing when no session is open. Runs on the RTSP thread only.\n"
     "static bool uesr_search_started;\n"
     "static void uesr_end_session(raopsr_t *ctx, const char *why) {\n"
     "\tif (!ctx->ht && !uesr_search_started && !ctx->active_remote.handle) return;\n"
     "\tLOG_INFO(\"[%p]: session ended: %s\", ctx, why);\n"
     "\tpthread_mutex_lock(&uesr_meta_lock);\n"
     "\tuesr_cover_seq++;\n"
     "\tpthread_mutex_unlock(&uesr_meta_lock);\n"
     "\tctx->raop_cb(ctx->owner, RAOP_STOP);\n"
     "\tpthread_mutex_lock(&uesr_ht_lock);\n"
     "\tpthread_mutex_lock(&uesr_meta_lock);\n"
     "\traopsr_metadata_free(&ctx->metadata);\n"
     "\tpthread_mutex_unlock(&uesr_meta_lock);\n"
     "\traopst_end(ctx->ht);\n"
     "\tctx->ht = NULL;\n"
     "\tpthread_mutex_unlock(&uesr_ht_lock);\n"
     "\tctx->hport = -1;\n"
     "\tif (ctx->active_remote.handle) mdnssd_close(ctx->active_remote.handle);\n"
     "\tif (uesr_search_started) pthread_join(ctx->search_thread, NULL);\n"
     "\tuesr_search_started = false;\n"
     "\tmemset(&ctx->active_remote, 0, sizeof(ctx->active_remote));\n"
     "\tNFREE(ctx->rtsp.aeskey);\n"
     "\tNFREE(ctx->rtsp.aesiv);\n"
     "\tNFREE(ctx->rtsp.fmtp);\n"
     "}\n\n"
     "static void *rtsp_thread(void *arg) {", 1),
    ("\t\t\t\tif (sock != -1) ctx->peer.s_addr = peer.sin_addr.s_addr;\n",
     "\t\t\t\tif (sock != -1) {\n"
     "\t\t\t\t\tctx->peer.s_addr = peer.sin_addr.s_addr;\n"
     "\t\t\t\t\t// keep-alive, so that a phone that went out of range is noticed (6 = IPPROTO_TCP; 4, 5, 6 = TCP_KEEPIDLE, TCP_KEEPINTVL, TCP_KEEPCNT)\n"
     "\t\t\t\t\tint uesr_on = 1, uesr_idle = 20, uesr_intvl = 5, uesr_cnt = 3;\n"
     "\t\t\t\t\tsetsockopt(sock, SOL_SOCKET, SO_KEEPALIVE, &uesr_on, sizeof(uesr_on));\n"
     "\t\t\t\t\tsetsockopt(sock, 6, 4, &uesr_idle, sizeof(uesr_idle));\n"
     "\t\t\t\t\tsetsockopt(sock, 6, 5, &uesr_intvl, sizeof(uesr_intvl));\n"
     "\t\t\t\t\tsetsockopt(sock, 6, 6, &uesr_cnt, sizeof(uesr_cnt));\n"
     "\t\t\t\t}\n", 1),
    ("\t\tif (n < 0) {\n\t\t\tclosesocket(sock);\n\t\t\tLOG_INFO(\"RTSP close %u\", sock);\n\t\t\tsock = -1;\n",
     "\t\tif (n < 0) {\n\t\t\tclosesocket(sock);\n\t\t\tLOG_INFO(\"RTSP close %u\", sock);\n\t\t\tsock = -1;\n"
     "\t\t\tuesr_end_session(ctx, \"the connection failed\");\n", 1),
    ("\t\t\tclosesocket(sock);\n\t\t\tsock = -1;\n\t\t\tcontinue;\n",
     "\t\t\tclosesocket(sock);\n\t\t\tsock = -1;\n\t\t\tuesr_end_session(ctx, \"its connection was idle and another one waited\");\n\t\t\tcontinue;\n", 1),
    ("\t\tif (!res) {\n\t\t\tclosesocket(sock);\n\t\t\tLOG_INFO(\"RTSP close %u\", sock);\n\t\t\tsock = -1;\n",
     "\t\tif (!res) {\n\t\t\tclosesocket(sock);\n\t\t\tLOG_INFO(\"RTSP close %u\", sock);\n\t\t\tsock = -1;\n"
     "\t\t\tuesr_end_session(ctx, \"the connection closed\");\n", 1),
    ("\t\tNFREE(ctx->rtsp.aeskey);\n\t\tNFREE(ctx->rtsp.aesiv);\n\t\tNFREE(ctx->rtsp.fmtp);\n\n\t\tif ((p = strcasestr(body, \"rsaaeskey\")) != NULL) {",
     "\t\tuesr_end_session(ctx, \"a new ANNOUNCE came with a session still open\");\n"
     "\t\tNFREE(ctx->rtsp.aeskey);\n\t\tNFREE(ctx->rtsp.aesiv);\n\t\tNFREE(ctx->rtsp.fmtp);\n\n\t\tif ((p = strcasestr(body, \"rsaaeskey\")) != NULL) {", 1),
    ("\t\tpthread_create(&ctx->search_thread, NULL, &search_remote, ctx);\n",
     "\t\tuesr_search_started = (pthread_create(&ctx->search_thread, NULL, &search_remote, ctx) == 0);\n", 1),
    ("\t\tht = raopst_init(ctx->host, ctx->peer,",
     "\t\tif (ctx->ht) {\n"
     "\t\t\tLOG_WARN(\"[%p]: SETUP with a streamer still open; it is ended first\", ctx);\n"
     "\t\t\tpthread_mutex_lock(&uesr_ht_lock);\n"
     "\t\t\traopst_end(ctx->ht);\n"
     "\t\t\tctx->ht = NULL;\n"
     "\t\t\tpthread_mutex_unlock(&uesr_ht_lock);\n"
     "\t\t}\n"
     "\t\tht = raopst_init(ctx->host, ctx->peer,", 1),
    ("\t\tpthread_join(ctx->search_thread, NULL);\n\t\tmemset(&ctx->active_remote, 0, sizeof(ctx->active_remote));\n",
     "\t\tif (uesr_search_started) pthread_join(ctx->search_thread, NULL);\n\t\tuesr_search_started = false;\n"
     "\t\tmemset(&ctx->active_remote, 0, sizeof(ctx->active_remote));\n", 1),
]

# crosstools' cross_net.c, in a copy: a request body whose Content-Type begins with "image/" is read off the socket in
# pieces of 2 KB and discarded, in place of being read whole into memory.
CROSSNET_FIX = [
    ("\tif (body && len && *len > 0) {\n\t\tint size = 0;\n",
     "\tif (body && len && *len > 0) {\n"
     "\t\tchar *uesr_type = kd_lookup(rkd, \"Content-Type\");\n"
     "\t\tif (uesr_type && !strncasecmp(uesr_type, \"image/\", 6)) {\n"
     "\t\t\tchar uesr_drop[2048];\n"
     "\t\t\tint uesr_left = *len;\n"
     "\t\t\twhile (uesr_left > 0) {\n"
     "\t\t\t\tint bytes = recv(sock, uesr_drop, uesr_left < (int) sizeof(uesr_drop) ? uesr_left : (int) sizeof(uesr_drop), 0);\n"
     "\t\t\t\tif (bytes <= 0) break;\n"
     "\t\t\t\tuesr_left -= bytes;\n"
     "\t\t\t}\n"
     "\t\t\t*body = NULL;\n"
     "\t\t\treturn true;\n"
     "\t\t}\n"
     "\t\tint size = 0;\n", 1),
]

# libmdns' mdnsd.c, in a copy of the mdnssvc folder: IP_MULTICAST_IF is set again from the LAN address before each
# multicast send, so that a network interface made anew (a Wi-Fi restart) is found.
MDNS_FIX = [
    ("static int create_recv_sock(uint32_t host) {",
     "static uint32_t uesr_mc_host;   /* the LAN address, for IP_MULTICAST_IF before each send */\n\n"
     "static int create_recv_sock(uint32_t host) {", 1),
    ("\tmreq.imr_interface.s_addr = host;\n",
     "\tmreq.imr_interface.s_addr = host;\n\tuesr_mc_host = host;\n", 1),
    ("\treturn sendto(fd, data, len, 0, (struct sockaddr *) &toaddr, sizeof(struct sockaddr_in));",
     "\t/* the interface's number is looked up again from the address: a Wi-Fi restart makes a new network interface */\n"
     "\tif (uesr_mc_host) setsockopt(fd, IPPROTO_IP, IP_MULTICAST_IF, (char*) &uesr_mc_host, sizeof(uesr_mc_host));\n"
     "\treturn sendto(fd, data, len, 0, (struct sockaddr *) &toaddr, sizeof(struct sockaddr_in));", 1),
]


def replace_in(path, fixes, what):
    """Applies (old, new[, count]) replacements to one file; its line ends are set aside while the changes are made."""
    with open(path, encoding="latin1", newline="") as f:
        text = f.read()
    crlf = "\r\n" in text
    text = text.replace("\r\n", "\n")
    for fix in fixes:
        old, new = fix[0], fix[1]
        count = fix[2] if len(fix) > 2 else 1
        if text.count(old) != count:
            raise common.Failed("%s: %d matches for %r, expected %d" % (what, text.count(old), old[:60], count))
        text = text.replace(old, new)
    with open(path, "w", encoding="latin1", newline="") as f:
        f.write(text.replace("\n", "\r\n") if crlf else text)
    common.say("%s: %d replacements" % (what, len(fixes)))


def compile_all(jobs, env):
    with concurrent.futures.ThreadPoolExecutor(max_workers=os.cpu_count() or 4) as pool:
        for f in [pool.submit(common.run, cmd, env) for cmd in jobs]:
            f.result()


def build(opts):
    work = opts["work"]
    zig = opts["zig"]
    env = common.zig_env(work)
    maps = common.prefix_maps(work, common.zig_dir(zig))
    deps = common.prepare("deps_airplay.json", opts)
    src = common.copy_in("apps/helpers/airplay/src", "src", work)
    atomics = common.copy_in("apps/helpers/sxmrelay/armv5_atomics.c", "src/armv5_atomics.c", work)

    # Mbed TLS, default configuration, every file of its library folder
    mbed = deps["mbedtls"]
    mbed_lib = os.path.join(mbed, "library")
    mbed_obj = os.path.join(work, "obj", "mbedtls")
    os.makedirs(mbed_obj, exist_ok=True)
    names = sorted(f for f in os.listdir(mbed_lib) if f.endswith(".c"))
    objs = [os.path.join(mbed_obj, n[:-2] + ".o") for n in names]
    common.say("compiling Mbed TLS: %d files" % len(names))
    compile_all([[zig, "cc", "-c"] + TARGET + MBED_FLAGS
                 + ["-I", os.path.join(mbed, "include"), "-I", mbed_lib] + maps
                 + ["-o", o, os.path.join(mbed_lib, n)] for n, o in zip(names, objs)], env)
    os.makedirs(os.path.join(work, "lib"), exist_ok=True)
    libmbed = os.path.join(work, "lib", "libmbed.a")
    if os.path.exists(libmbed):
        os.remove(libmbed)
    common.run([zig, "ar", "rcs", libmbed] + objs, env)

    # libraop's src with the patch and the replacements; copies of cross_net.c and of the mdnssvc folder
    gen = os.path.join(work, "gen")
    patched = os.path.join(gen, "libraop_patched")
    if os.path.isdir(patched):
        shutil.rmtree(patched)
    shutil.copytree(os.path.join(deps["libraop"], "src"), patched)
    common.run(["git", "apply", "--ignore-whitespace", os.path.join(src, "libraop_uesr.patch")], cwd=patched)
    common.say("libraop_uesr.patch applied")
    replace_in(os.path.join(patched, "raop_streamer.c"), STREAMER_FIX, "raop_streamer.c")
    replace_in(os.path.join(patched, "raop_server.c"), SERVER_FIX, "raop_server.c")
    crosstools = deps["crosstools"]
    cross_net = os.path.join(gen, "crosstools_patched", "cross_net.c")
    os.makedirs(os.path.dirname(cross_net), exist_ok=True)
    shutil.copyfile(os.path.join(crosstools, "src", "cross_net.c"), cross_net)
    replace_in(cross_net, CROSSNET_FIX, "cross_net.c")
    libmdns = deps["libmdns"]
    mdnssvc = os.path.join(gen, "mdnssvc_patched")
    if os.path.isdir(mdnssvc):
        shutil.rmtree(mdnssvc)
    shutil.copytree(deps["mdnssvc"], mdnssvc)
    replace_in(os.path.join(mdnssvc, "mdnsd.c"), MDNS_FIX, "mdnsd.c")

    dmap = deps["dmap-parser"]
    includes = [
        os.path.join(src, "shiminc"),            # the <openssl/...> stand-ins, first so that they are found
        src,
        patched,
        os.path.join(crosstools, "src"),
        os.path.join(libmdns, "targets", "include"),
        os.path.join(libmdns, "targets", "include", "mdnssvc"),
        os.path.join(libmdns, "targets", "include", "mdnssd"),
        dmap,
        os.path.join(mbed, "include"),
    ]
    sources = [                                   # the link order is part of the result
        os.path.join(src, "main.c"),
        os.path.join(src, "encoder.c"),
        os.path.join(src, "ssl_compat.c"),
        atomics,
        os.path.join(patched, "raop_server.c"),
        os.path.join(patched, "raop_streamer.c"),
        os.path.join(patched, "alac.c"),
        cross_net,
        os.path.join(crosstools, "src", "cross_log.c"),
        os.path.join(crosstools, "src", "cross_util.c"),
        os.path.join(crosstools, "src", "cross_thread.c"),
        os.path.join(crosstools, "src", "platform.c"),
        os.path.join(mdnssvc, "mdns.c"),
        os.path.join(mdnssvc, "mdnsd.c"),
        os.path.join(deps["mdnssd"], "mdnssd.c"),
        os.path.join(dmap, "dmap_parser.c"),
    ]
    inc = []
    for i in includes:
        inc += ["-I", i]
    obj_dir = os.path.join(work, "obj", "airplay")
    os.makedirs(obj_dir, exist_ok=True)
    objs = [os.path.join(obj_dir, os.path.basename(s)[:-2] + ".o") for s in sources]
    common.say("compiling the receiver: %d files" % len(sources))
    compile_all([[zig, "cc", "-c"] + TARGET + COMMON + inc + maps + ["-o", o, s] for s, o in zip(sources, objs)], env)

    out = os.path.join(work, "out")
    os.makedirs(out, exist_ok=True)
    exe = os.path.join(out, "uesr-airplay")
    common.run([zig, "cc"] + TARGET + ["-o", exe] + objs + [libmbed] + LINK, env)
    common.say("linked %s (%d bytes)" % (exe, os.path.getsize(exe)))
    return common.compare({"apps/AirPlay/uesr-airplay": exe})


if __name__ == "__main__":
    raise SystemExit(common.main_wrapper(build))
