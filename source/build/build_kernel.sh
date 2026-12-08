#!/bin/sh
# build_kernel.sh: builds the kernel package's Modified kernel (kernel/Image, Linux 2.6.26.8-rt16 for the radio) from public sources and compares it with the released file.
#
# usage: sh build_kernel.sh --work DIR [--cache DIR] [--local DIR]... [--git squeezeos=DIR] [--jobs N]
#   --work DIR            an empty folder (or one this script used before); everything is made inside it
#   --cache DIR           the folder of the downloads (default: DIR/cache of --work); fetch_all.py fills it
#   --local DIR           a folder holding the downloads of deps_kernel.json, found by file name and checked by SHA-256
#                         (repeatable); a file not found there is downloaded from its address
#   --git squeezeos=DIR   an existing clone of the SqueezeOS repository holding the pinned commit; without it the
#                         repository is cloned from its address into the work folder
#   --jobs N              parallel compile jobs (default: the number of processors)
#
# Runs on x86-64 Linux. Needs: sh, gcc, make, patch, perl, tar, bzip2, xz, gzip, git, curl (only when downloading),
# sha256sum, and the 32-bit C library (the cross compiler is an i686 program). The steps:
#   1. the downloads, checked against deps_kernel.json
#   2. the cross compiler (Sourcery G++ Lite 2010q1-202) and GNU make 3.81, built from source
#   3. Linux 2.6.26 with the 1,313 patches of the SqueezeOS series, then the kernel package's own patches
#      (source/kernel/source/kernel/series) and its configuration
#   4. vmlinux and Image, with the banner fields the released kernel records
#   5. out/kernel/Image compared with the "kernel/Image" line of expected.sha256
set -eu

here=$(cd -- "$(dirname -- "$0")" && pwd)
deps="$here/deps_kernel.json"
kpkg="$here/../kernel/source/kernel"

# The released kernel's banner: "Linux version 2.6.26.8-rt16 (build@build-server) (gcc version 4.4.1 (Sourcery G++
# Lite 2010q1-202) ) #2 PREEMPT RT <build line>". 2.6.26's scripts/mkcompile_h takes the user and host from `whoami`
# and `hostname`, so the build runs with two one-line stand-ins first on PATH; the number and the build line go in
# through KBUILD_BUILD_VERSION and KBUILD_BUILD_TIMESTAMP.
BUILD_USER=build
BUILD_HOST=build-server
BUILD_VERSION=2
BUILD_LINE='hf Sun Dec 06 22:17 EST 2026'

work=""; locals=""; squeezeos=""; jobs=""; cache=""
while test $# -gt 0; do
	case "$1" in
		--work) work=$2; shift 2 ;;
		--cache) cache=$2; shift 2 ;;
		--local) locals="$locals
$2"; shift 2 ;;
		--git) case "$2" in squeezeos=*) squeezeos=${2#squeezeos=} ;; *) echo "unknown --git name: $2" >&2; exit 2 ;; esac; shift 2 ;;
		--jobs) jobs=$2; shift 2 ;;
		*) echo "unknown argument: $1" >&2; exit 2 ;;
	esac
done
test -n "$work" || { echo "usage: sh build_kernel.sh --work DIR [--cache DIR] [--local DIR]... [--git squeezeos=DIR] [--jobs N]" >&2; exit 2; }
mkdir -p "$work"
work=$(cd -- "$work" && pwd)
jobs=${jobs:-$(nproc)}
cache=${cache:-$work/cache}
mkdir -p "$cache"
cache=$(cd -- "$cache" && pwd)
logs="$work/logs"
mkdir -p "$logs" "$work/src" "$work/tools" "$work/out/kernel"

fail() { echo "FAILED: $*" >&2; exit 1; }

# dep NAME FIELD: one field of one entry of deps_kernel.json (the file keeps each entry's fields as plain strings)
dep() {
	tr -d '\n' < "$deps" | tr '}' '\n' | grep "\"name\": *\"$1\"" \
		| sed -n "s/.*\"$2\": *\"\([^\"]*\)\".*/\1/p"
}

# fetch NAME: the checked archive of one entry, in the cache; prints its path
fetch() {
	url=$(dep "$1" url); sum=$(dep "$1" sha256); file="$cache/${url##*/}"
	if ! { test -f "$file" && echo "$sum  $file" | sha256sum -c --status -; }; then
		rm -f "$file"
		echo "$locals" | while IFS= read -r d; do
			test -n "$d" || continue
			find -L "$d" -type f -name "${url##*/}" 2>/dev/null
		done > "$cache/.candidates"
		while IFS= read -r c; do
			if echo "$sum  $c" | sha256sum -c --status -; then
				cp "$c" "$file"; echo "FETCH $1: taken from $c" >&2; break
			fi
		done < "$cache/.candidates"
		rm -f "$cache/.candidates"
		if test ! -f "$file"; then
			echo "FETCH $1: downloading $url" >&2
			curl -L --fail --silent --show-error --output "$file.part" "$url" || fail "download of $url"
			mv "$file.part" "$file"
		fi
		echo "$sum  $file" | sha256sum -c --status - || fail "${url##*/}: SHA-256 is not $sum"
	fi
	echo "$file"
}

# place NAME: unpack one archive entry into the work folder at its "place", without its top folder
place() {
	file=$(fetch "$1") && test -f "$file" || fail "no checked archive for $1"
	dest="$work/$(dep "$1" place)"; strip=$(dep "$1" strip)
	rm -rf "$dest"; mkdir -p "$dest"
	tar -xf "$file" -C "$dest" --strip-components=1 "$strip" || fail "unpacking $file"
	echo "PLACED $1 -> $(dep "$1" place)"
}

# --- 1. sources -------------------------------------------------------------------------------------------------
place linux
place toolchain
place make

commit=$(dep squeezeos commit); subdir=$(dep squeezeos subdir); pdir="$work/$(dep squeezeos place)"
# the patch files exactly as committed: no line-end conversion
g() { git -c 'safe.directory=*' -c core.autocrlf=false -c core.eol=lf "$@"; }
if test -z "$squeezeos"; then
	squeezeos="$cache/squeezeos.git"
	if test ! -d "$squeezeos"; then
		echo "FETCH squeezeos: cloning $(dep squeezeos url)"
		g clone --bare --quiet "$(dep squeezeos url)" "$squeezeos" || fail "git clone"
	fi
fi
g -C "$squeezeos" cat-file -e "$commit^{commit}" 2>/dev/null \
	|| g -C "$squeezeos" fetch --quiet "$(dep squeezeos url)" "$commit" || fail "commit $commit not found"
rm -rf "$pdir"; mkdir -p "$pdir"
# only the series and the folders it names are taken
g -C "$squeezeos" show "$commit:$subdir/series" > "$pdir/series" || fail "git show $commit:$subdir/series"
folders=$(grep -vE '^[[:space:]]*(#|$)' "$pdir/series" | sed 's/[[:space:]].*//; s,/.*,,' | sort -u)
for f in $folders; do
	mkdir -p "$pdir/$f"
	g -C "$squeezeos" archive --format=tar "$commit:$subdir/$f" > "$work/src/squeezeos-patches.tar" || fail "git archive $f"
	tar -xf "$work/src/squeezeos-patches.tar" -C "$pdir/$f"
done
rm -f "$work/src/squeezeos-patches.tar"
echo "PLACED squeezeos $commit:$subdir -> $(dep squeezeos place)"

# --- 2. tools ---------------------------------------------------------------------------------------------------
tc="$work/tools/arm-2010q1/bin/arm-none-linux-gnueabi-"
"${tc}gcc" --version | head -n 1 | grep -q 'Sourcery G++ Lite 2010q1-202) 4.4.1' \
	|| fail "the cross compiler does not run (is the 32-bit C library installed?)"
mk="$work/tools/make-3.81"
if test ! -x "$mk/bin/make"; then
	(
		cd "$work/src/make-3.81"
		# gnu89 and the two renames let this 2006 source compile with a current host compiler and C library
		./configure --prefix="$mk" CFLAGS="-O2 -std=gnu89" > "$logs/make381_configure.log" 2>&1
		sed -i 's/__alloca/alloca/g; s/__stat/stat/g' glob/glob.c
		make > "$logs/make381_build.log" 2>&1
		make install >> "$logs/make381_build.log" 2>&1
	) || fail "building GNU make 3.81 (see $logs)"
fi
"$mk/bin/make" --version | head -n 1 | grep -q 'GNU Make 3.81' || fail "GNU make 3.81 did not build"
echo "tools: $("${tc}gcc" --version | head -n 1); $("$mk/bin/make" --version | head -n 1)"

# --- 3. kernel tree ---------------------------------------------------------------------------------------------
kdir="$work/src/linux-2.6.26"
: > "$logs/patch.log"
n=0
for entry in $(grep -vE '^[[:space:]]*(#|$)' "$pdir/series" | sed 's/[[:space:]].*//'); do
	patch -d "$kdir" -p1 --batch --forward < "$pdir/$entry" >> "$logs/patch.log" 2>&1 \
		|| fail "SqueezeOS patch $entry (see $logs/patch.log)"
	n=$((n + 1))
done
echo "SqueezeOS patches applied: $n"
test "$n" = 1313 || fail "expected 1313 SqueezeOS patches"
# Perl 5.22 and later reject defined(@array) in this host script
sed -i 's/if (!defined(@val))/if (!@val)/' "$kdir/kernel/timeconst.pl"
n=0
for entry in $(grep -vE '^[[:space:]]*(#|$)' "$kpkg/series" | tr -d '\r'); do
	tr -d '\r' < "$kpkg/$entry" | patch -d "$kdir" -p1 --batch --forward >> "$logs/patch.log" 2>&1 \
		|| fail "kernel package patch $entry (see $logs/patch.log)"
	n=$((n + 1))
done
echo "kernel package patches applied: $n"
if find "$kdir" -name '*.rej' | grep -q .; then fail "patch rejects in $kdir"; fi

# The configuration is copied as it is, with no `make oldconfig` (which would write a new date line into it). The
# kernel carries it (CONFIG_IKCONFIG) gzip-compressed, and gzip records the file's modification time in its header,
# so .config gets the time its own date line (line 4) states, in US Eastern standard time (UTC-5).
cp "$kpkg/config-2.6.26.8-rt16" "$kdir/.config"
stamp=$(sed -n '4s/^# //p' "$kdir/.config")
mtime=$(TZ=EST5 date -d "$stamp" +%s) || fail "cannot read the date line of the configuration: $stamp"
touch -d "@$mtime" "$kdir/.config"

# --- 4. build ---------------------------------------------------------------------------------------------------
nbin="$work/tools/neutral-id"
rm -rf "$nbin"; mkdir -p "$nbin"
printf '#!/bin/sh\necho %s\n' "$BUILD_USER" > "$nbin/whoami"
printf '#!/bin/sh\necho %s\n' "$BUILD_HOST" > "$nbin/hostname"
chmod 755 "$nbin/whoami" "$nbin/hostname"
kmake() {
	PATH="$nbin:$mk/bin:$work/tools/arm-2010q1/bin:$PATH" LC_ALL=C \
	KBUILD_BUILD_VERSION="$BUILD_VERSION" KBUILD_BUILD_TIMESTAMP="$BUILD_LINE" \
		"$mk/bin/make" -C "$kdir" ARCH=arm CROSS_COMPILE="$tc" HOSTCC="gcc -std=gnu89 -fcommon" "$@"
}
kmake silentoldconfig > "$logs/kernel_config.log" 2>&1 || fail "kernel configuration (see $logs/kernel_config.log)"
cmp -s "$kpkg/config-2.6.26.8-rt16" "$kdir/.config" || fail "the configuration was rewritten; it must stay as released"
kmake -j"$jobs" vmlinux Image > "$logs/kernel_build.log" 2>&1 \
	|| { grep -n -m 25 -E 'error:|Error' "$logs/kernel_build.log" >&2; fail "kernel build (see $logs/kernel_build.log)"; }
rel=$(cat "$kdir/include/config/kernel.release")
test "$rel" = "2.6.26.8-rt16" || fail "kernel release is $rel, expected 2.6.26.8-rt16"
test "$(stat -c %Y "$kdir/.config")" = "$mtime" || fail "the configuration's time changed during the build"
cp -f "$kdir/arch/arm/boot/Image" "$work/out/kernel/Image"
grep -E 'UTS_VERSION|LINUX_COMPILE_(BY|HOST)' "$kdir/include/linux/compile.h"

# --- 5. compare -------------------------------------------------------------------------------------------------
want=$(sed -n 's/^\([0-9a-f]\{64\}\)  kernel\/Image$/\1/p' "$here/expected.sha256")
got=$(sha256sum "$work/out/kernel/Image" | cut -d' ' -f1)
if test "$got" = "$want"; then
	echo "MATCH     $got  kernel/Image"
else
	echo "DIFFERENT $got  kernel/Image (released: $want)"
	exit 1
fi
