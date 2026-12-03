#!/bin/sh
# build.sh: build the Wi-Fi driver module ar6000.ko from the source in this folder (see BUILDING.md).
#
# usage: KERNEL_DIR=<kernel tree> CROSS_COMPILE=<compiler prefix> sh build.sh OUTPUT_DIR [RELEASED_KO]
#   KERNEL_DIR     the 2.6.26.8-rt16 kernel tree, prepared as BUILDING.md describes (with Module.symvers)
#   CROSS_COMPILE  the compiler prefix, for example <tools>/arm-2010q1/bin/arm-none-linux-gnueabi-
#   MAKE381_DIR    optional: a folder holding GNU make 3.81 as "make"; it is put first on PATH
#   OUTPUT_DIR     created if needed; receives ar6000.ko, build.log and a working copy of the source
#   RELEASED_KO    optional: the released ar6000.ko, compared with the result by tools/compare_ko.py
# The working copy is compiled mounted at /srv in a private mount namespace (unshare -rm), as the released module
# was, because the module records its source folder (BUILDING.md, "Comparing with the released module").
set -eu

here=$(cd "$(dirname "$0")" && pwd)
die() { echo "build.sh: $*" >&2; exit 1; }

if [ $# -lt 1 ] || [ $# -gt 2 ]; then
	sed -n '4,10p' "$0" >&2
	exit 2
fi
[ -n "${KERNEL_DIR:-}" ] || die "set KERNEL_DIR to the prepared kernel tree"
[ -n "${CROSS_COMPILE:-}" ] || die "set CROSS_COMPILE to the compiler prefix"
if [ -n "${MAKE381_DIR:-}" ]; then
	PATH="$MAKE381_DIR:$PATH"
	export PATH
fi
[ -d "$here/host" ] && [ -d "$here/include" ] || die "host/ and include/ are not beside build.sh"
[ -d "$KERNEL_DIR" ] || die "no folder $KERNEL_DIR"
KERNEL_DIR=$(cd "$KERNEL_DIR" && pwd)
rel=$(cat "$KERNEL_DIR/include/config/kernel.release" 2>/dev/null || true)
[ "$rel" = "2.6.26.8-rt16" ] || die "KERNEL_DIR is not a prepared 2.6.26.8-rt16 tree (kernel.release: ${rel:-missing})"
[ -x "$KERNEL_DIR/scripts/mod/modpost" ] || die "KERNEL_DIR has no scripts/mod/modpost: run modules_prepare (BUILDING.md)"
[ -s "$KERNEL_DIR/Module.symvers" ] || die "KERNEL_DIR has no Module.symvers (BUILDING.md, step 3)"
"${CROSS_COMPILE}gcc" --version > /dev/null 2>&1 || die "cannot run ${CROSS_COMPILE}gcc"
cc_line=$("${CROSS_COMPILE}gcc" --version | sed -n 1p)
make_line=$(make --version 2> /dev/null | sed -n 1p || true)
[ "$make_line" = "GNU Make 3.81" ] || die "the first make on PATH is \"${make_line:-none}\", not GNU Make 3.81 (set MAKE381_DIR)"
case "$cc_line" in
	*"Sourcery G++ Lite 2010q1-202) 4.4.1"*) ;;
	*) echo "build.sh: warning: the compiler is \"$cc_line\", not Sourcery G++ Lite 2010q1-202 (GCC 4.4.1); the module will not match the released one" >&2 ;;
esac

out=$1
mkdir -p "$out"
out=$(cd "$out" && pwd)

# The working copy: OUTPUT_DIR/src.
work="$out/src"
if [ -e "$work" ]; then
	[ -f "$work/.build.sh-copy" ] || die "$work exists and was not made by build.sh; move it away or choose another OUTPUT_DIR"
	rm -rf "$work"
fi
mkdir "$work"
: > "$work/.build.sh-copy"
cp -R "$here/host" "$here/include" "$work/"

# The released module was compiled with its source mounted at /srv, so it records
# /srv/host/os/linux/ar6000_drv.c. The same is done here in a private mount namespace (no root needed; /srv is
# unchanged outside the build). Where unprivileged namespaces are not allowed, the build runs in the working copy.
export KERNEL_SOURCE="$KERNEL_DIR" CROSS_COMPILE
if [ -d /srv ] && unshare -rm sh -c 'mount --bind "$1" /srv && [ -f /srv/.build.sh-copy ]' sh "$work" 2> /dev/null; then
	echo "building in $work, mounted at /srv"
	ok=1
	unshare -rm sh -c 'mount --bind "$1" /srv && cd /srv/host && make LDFLAGS=""' sh "$work" > "$out/build.log" 2>&1 || ok=0
else
	echo "build.sh: warning: cannot mount the working copy at /srv here (unshare -rm); building in $work, so the module records that folder instead of /srv and differs from the released one in that string and the bytes after it" >&2
	ok=1
	( cd "$work/host" && make LDFLAGS="" ) > "$out/build.log" 2>&1 || ok=0
fi
if [ $ok -ne 1 ]; then
	tail -n 30 "$out/build.log" >&2
	die "the build failed; the log is $out/build.log"
fi
ko="$work/host/os/linux/ar6000.ko"
[ -s "$ko" ] || die "no $ko after the build"
cp -f "$ko" "$out/ar6000.ko"

echo "compiler: $cc_line"
echo "compiler warnings: $(grep -c 'warning:' "$out/build.log" || true)"
echo "module: $out/ar6000.ko"
echo "size: $(wc -c < "$out/ar6000.ko" | tr -d ' ') bytes"
echo "sha256: $(sha256sum "$out/ar6000.ko" | cut -d ' ' -f 1)"

status=0
if command -v python3 > /dev/null 2>&1; then
	python3 -I "$here/tools/compare_ko.py" symvers "$KERNEL_DIR/Module.symvers" "$out/ar6000.ko" || status=1
	if [ $# -eq 2 ]; then
		python3 -I "$here/tools/compare_ko.py" compare "$2" "$out/ar6000.ko" || status=1
	fi
else
	echo "python3 not found: run tools/compare_ko.py by hand (BUILDING.md)"
fi
exit $status
