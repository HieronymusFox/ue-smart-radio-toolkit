#!/bin/sh
# install.sh - puts one of two kernels on a Squeezebox Radio or UE Smart Radio running Community Firmware 9.0.2: the Modified kernel or the Community 9.0.2 kernel (Original); run on the radio from the package's folder: sh install.sh [--original] [--accept-unknown] | --check | --state
#
#   sh install.sh               the Modified kernel
#   sh install.sh --original    the Community 9.0.2 kernel (Original)
#   sh install.sh --check       check only; changes nothing
#   sh install.sh --state       one line saying which kernel the radio has; changes nothing
#   --accept-unknown            with either of the first two: also replace a kernel that is neither of the two
#
# How it works. The radio's flash holds its kernel in a volume named "kernel". The kernel asked for is written to a
# new volume, read back and compared with the package's checksum, and only then given the name "kernel" in one step;
# the kernel the radio had keeps its volume under the name "kernel_prev" (one earlier kernel is kept, an older one is
# removed). The radio uses the new kernel after its next restart. The backup firmware, the root file systems and the
# boot loader are never written.
#
# A firmware update replaces the kernel with the one of that firmware. Run this script again afterwards.
#
# The Modified kernel was first published on 2026-12-01 in the Wi-Fi & Kernel package and rebuilt on 2026-12-02 with
# only its build line changed (the builder's name and the date; the code is the same). A radio with that first build
# counts as having the Modified kernel: VERSION names it as earlier_md5 and earlier_uname.
#
# From 0.1.4 the Modified kernel's build line carries "hf" (`uname -v` on the radio: "#2 PREEMPT RT hf ..."), so it
# can be told from the firmware's own kernel, whose number (2.6.26.8-rt16) it shares. The number is not changed: the
# radio finds and loads its drivers by it. Only the build line differs from the build of 2026-12-02, which counts as
# the Modified kernel too: VERSION names it as earlier2_md5 and earlier2_uname.
#
# 0.1.5: an earlier build still counts as the Modified kernel for --state, for the refusal of an unknown kernel and for
# putting the Original back; but sh install.sh replaces it with the package's build (before, it did nothing there).

# KERNEL_TEST_ROOT and KERNEL_TEST_TOOLS are for tests on another computer only: a folder that stands in for the
# radio's file system, and a folder of stand-ins for the flash tools.
R=${KERNEL_TEST_ROOT:-}
UBI=${KERNEL_TEST_TOOLS:-/usr/sbin}
HERE=`dirname "$0"`
SYS=$R/sys/class/ubi
LEB=129024
# the volume number Standalone Radio Apps needs for its own volume: never taken for a kernel
APPS_ID=5
MOD_NAME="Modified kernel"
ORIG_NAME="Community 9.0.2 kernel (Original)"

say() { echo "$*"; }
# 0.1.5: a refusal, where nothing on the radio was changed, is the line "STOPPED: <reason>" and the end with 1 (the
# form the Toolkit reads from a package). Once this run has changed the volumes (PARTWAY is set), a failure prints the
# reason alone and ends with 3: stopped part way, and running the script again finishes or undoes it (its tidy step
# takes up what was left).
PARTWAY=
stop() {
	if [ -n "$PARTWAY" ]; then echo "$*"; exit 3; fi
	echo "STOPPED: $*"; exit 1
}

value() { sed -n "s/^$1=//p" "$HERE/VERSION" | head -1; }

# the number of the volume with this name, or nothing
vol_of() {
	for d in $SYS/ubi0_*; do
		[ -f $d/name ] || continue
		[ "`cat $d/name`" = "$1" ] && { echo ${d##*ubi0_}; return; }
	done
}

# a way to read volume $1: NODE is set to a file that reads it
node_of() {
	if [ -n "$R" ]; then
		NODE=$R/dev/vol_$1
	else
		mm=`cat $SYS/ubi0_$1/dev`
		NODE=/tmp/kernelpkg.node
		rm -f $NODE
		mknod $NODE c ${mm%%:*} ${mm##*:} || stop "could not make a device node for volume $1"
	fi
}

# the md5 of the first $2 bytes of volume $1
vol_md5() {
	node_of $1
	dd if=$NODE bs=4096 2>/dev/null | head -c $2 | md5sum | cut -c1-32
	[ -n "$R" ] || rm -f $NODE
}

# what the volume numbered $1 holds: IS is set to modified, original, or unknown. 0.1.5: EXACT is set to 1 where the
# volume holds the package's own build of the Modified kernel, and left empty for an earlier build (earlier_*,
# earlier2_*), which still counts as the Modified kernel
holds() {
	EXACT=
	if [ "`vol_md5 $1 $SIZE`" = "$MD5" ]; then IS=modified; EXACT=1
	elif [ -n "$EARLIER_MD5" ] && [ "`vol_md5 $1 $EARLIER_SIZE`" = "$EARLIER_MD5" ]; then IS=modified
	elif [ -n "$EARLIER2_MD5" ] && [ "`vol_md5 $1 $EARLIER2_SIZE`" = "$EARLIER2_MD5" ]; then IS=modified
	elif [ "`vol_md5 $1 $OWN_SIZE`" = "$OWN_MD5" ]; then IS=original
	else IS=unknown
	fi
}

uname_v() {
	if [ -n "$R" ]; then cat $R/test/uname_v; else uname -v; fi
}

name_of() {
	case $1 in modified) echo "$MOD_NAME" ;; original) echo "$ORIG_NAME" ;; *) echo "a kernel this package does not know" ;; esac
}

state() {
	run=`uname_v`
	case $IS in
	modified) { [ "$run" = "$UNAME" ] || { [ -n "$EARLIER_UNAME" ] && [ "$run" = "$EARLIER_UNAME" ]; } || { [ -n "$EARLIER2_UNAME" ] && [ "$run" = "$EARLIER2_UNAME" ]; }; } && say "STATE: modified" || say "STATE: modified, restart needed" ;;
	original) [ "$run" = "$OWN_UNAME" ] && say "STATE: original" || say "STATE: original, restart needed" ;;
	*) say "STATE: unknown" ;;
	esac
}

rmvol() {
	[ -n "`vol_of $1`" ] || return 0
	$UBI/ubirmvol /dev/ubi0 -N $1 >/dev/null || stop "could not remove the volume $1"
	PARTWAY=1
	say "removed the leftover volume $1"
}

check() {
	[ -f "$HERE/VERSION" ] && [ -f "$HERE/Image" ] && [ -f "$HERE/Image.original" ] || stop "VERSION, Image and Image.original must be in the folder of this script"
	VER=`value version`; SIZE=`value size`; MD5=`value md5`; UNAME=`value uname`
	OWN_SIZE=`value own_size`; OWN_MD5=`value own_md5`; OWN_UNAME=`value own_uname`; FIRMWARE=`value firmware`
	EARLIER_SIZE=`value earlier_size`; EARLIER_MD5=`value earlier_md5`; EARLIER_UNAME=`value earlier_uname`
	EARLIER2_SIZE=`value earlier2_size`; EARLIER2_MD5=`value earlier2_md5`; EARLIER2_UNAME=`value earlier2_uname`
	[ -n "$SIZE" ] && [ -n "$MD5" ] && [ -n "$OWN_SIZE" ] && [ -n "$OWN_MD5" ] || stop "VERSION is not complete"
	grep -q -E 'Hardware[[:space:]]*:[[:space:]]*(Baby|Logitech MX25 Baby Board)' $R/proc/cpuinfo 2>/dev/null || stop "this is not a Squeezebox Radio or UE Smart Radio"
	fw=`head -1 $R/etc/squeezeos.version 2>/dev/null`
	[ "$fw" = "$FIRMWARE" ] || stop "these kernels are made for firmware $FIRMWARE; the radio has \"$fw\""
	! grep -q cramfs_bak $R/proc/cmdline 2>/dev/null || stop "the radio is running its backup firmware; start it normally first"
	for t in ubimkvol ubiupdatevol ubirename ubirmvol; do
		[ -x $UBI/$t ] || stop "the flash tool $t is missing"
	done
	[ -z "`vol_of kernel_upg`" ] || stop "a firmware update is under way (the volume kernel_upg exists); let it finish first"
	[ "`md5sum < "$HERE/Image" | cut -c1-32`" = "$MD5" ] && [ "`wc -c < "$HERE/Image"`" -eq "$SIZE" ] || stop "the Image file is damaged (its checksum is not the one in VERSION)"
	[ "`md5sum < "$HERE/Image.original" | cut -c1-32`" = "$OWN_MD5" ] && [ "`wc -c < "$HERE/Image.original"`" -eq "$OWN_SIZE" ] || stop "the Image.original file is damaged (its checksum is not the one in VERSION)"
	K=`vol_of kernel`
	[ -n "$K" ] || stop "the radio has no volume named kernel"
	holds $K
	EARLIER_LINE="the radio has an earlier build of the $MOD_NAME; installing puts the build of package $VER on it"
}

# what an interrupted run left behind: an unfinished new volume; a kernel set aside whose new name was not given yet
tidy() {
	rmvol kernel_new
	rmvol kernel_drop
	o=`vol_of kernel_old`
	if [ -n "$o" ]; then
		if [ -z "`vol_of kernel_prev`" ]; then
			$UBI/ubirename /dev/ubi0 kernel_old kernel_prev >/dev/null || stop "could not rename the volume kernel_old"
			PARTWAY=1
		else
			rmvol kernel_old
		fi
	fi
}

# puts the kernel $1 (modified or original) on the radio
put() {
	want=$1
	if [ $want = modified ]; then img="$HERE/Image"; wsize=$SIZE; wmd5=$MD5; else img="$HERE/Image.original"; wsize=$OWN_SIZE; wmd5=$OWN_MD5; fi
	if [ $IS = unknown ] && [ -z "$ACCEPT" ]; then
		stop "the radio's kernel is neither the $ORIG_NAME nor the $MOD_NAME; add --accept-unknown to replace it (it is kept on the radio as kernel_prev); nothing is changed"
	fi
	tidy
	# 0.1.5: the leftovers of an earlier run are tidied away; a refusal from here until the new volume exists leaves
	# the radio as tidy left it
	PARTWAY=
	# 0.1.5: nothing to do only where the volume holds exactly what is asked for; an earlier build of the Modified
	# kernel is replaced by the package's build, by the same steps as any other kernel
	# 1.0.7: volume number 5 is the one Standalone Radio Apps needs for its own volume. A kernel volume made by an
	# earlier package on a radio without the apps can sit on that number (a new volume used to take the lowest free
	# one). ON5 names such a volume; the kernel is then written again to a volume of another number, also where the
	# radio already has the kernel asked for
	SAME=; ON5=
	if [ $IS = $want ] && { [ $want = original ] || [ -n "$EXACT" ]; }; then SAME=1; fi
	[ "$K" = $APPS_ID ] && ON5=kernel
	[ "`vol_of kernel_prev`" = $APPS_ID ] && ON5=kernel_prev
	if [ -n "$SAME" ] && [ -z "$ON5" ]; then
		say "the radio already has the `name_of $want`; nothing to do"
		state
		return
	fi
	if [ -n "$SAME" ]; then
		say "the volume \"$ON5\" has the number the apps volume needs; the `name_of $want` is written again to a volume of another number"
	elif [ $IS = $want ]; then
		say "$EARLIER_LINE"
	fi
	need=`expr \( $wsize + $LEB - 1 \) / $LEB`
	have=`cat $SYS/ubi0/avail_eraseblocks`
	[ "$have" -ge "$need" ] || stop "the flash has $have free blocks; the kernel needs $need"
	# the new volume's number is chosen: the lowest free one above the apps volume's
	id=`expr $APPS_ID + 1`
	while [ -e $SYS/ubi0_$id ]; do id=`expr $id + 1`; done
	$UBI/ubimkvol /dev/ubi0 -n $id -N kernel_new -s $wsize >/dev/null || stop "could not make the new volume; nothing is changed"
	n=`vol_of kernel_new`
	[ -n "$n" ] || stop "the new volume did not appear; nothing is changed"
	PARTWAY=1
	node_of $n
	$UBI/ubiupdatevol $NODE "$img" >/dev/null
	rc=$?
	[ -n "$R" ] || rm -f $NODE
	got=`vol_md5 $n $wsize`
	if [ $rc != 0 ] || [ "$got" != "$wmd5" ]; then
		# with the new volume removed the radio is as it was (a refusal); if it stays, running again removes it
		$UBI/ubirmvol /dev/ubi0 -N kernel_new >/dev/null && PARTWAY=
		stop "the kernel did not read back as written (the new volume is removed); the radio's kernel is untouched"
	fi
	say "written and read back equal"
	# one step: the new volume becomes "kernel"; the kernel the radio had is set aside; an older kept one is marked
	# for removal
	if [ -n "$SAME" ] && [ "$ON5" = kernel ]; then
		# 1.0.7: the same kernel on a volume of another number: the copy on the apps volume's number is marked for
		# removal, and the kept kernel (kernel_prev) stays as it is
		$UBI/ubirename /dev/ubi0 kernel kernel_drop kernel_new kernel >/dev/null || stop "the rename failed; the radio's kernel is still in place"
	elif [ -n "`vol_of kernel_prev`" ]; then
		$UBI/ubirename /dev/ubi0 kernel_prev kernel_drop kernel kernel_old kernel_new kernel >/dev/null || stop "the rename failed; the radio's kernel is still in place"
	else
		$UBI/ubirename /dev/ubi0 kernel kernel_old kernel_new kernel >/dev/null || stop "the rename failed; the radio's kernel is still in place"
	fi
	# kept as before 0.1.5: the volumes are in a state this script did not foresee, so running it again is not known
	# to be the way on
	[ "`vol_of kernel`" = "$n" ] || { echo "STOP: after the rename the volumes are not as expected; run sh install.sh --state"; exit 1; }
	sync
	tidy
	sync
	if [ -n "$SAME" ] && [ "$ON5" = kernel ]; then
		say "the radio has the `name_of $want` (package $VER) on a volume of another number; number $APPS_ID is free for the apps volume"
	else
		say "the radio has the `name_of $want` (package $VER); the kernel it had is kept as kernel_prev"
	fi
	say "it is used after the next restart (type: reboot)"
	IS=$want
	state
}

WANT=modified; ACCEPT=; MODE=put
for a in "$@"; do
	case "$a" in
	--original) WANT=original ;;
	--accept-unknown) ACCEPT=1 ;;
	--check) MODE=check ;;
	--state) MODE=state ;;
	*) echo "usage: sh install.sh [--original] [--accept-unknown] | --check | --state"; exit 2 ;;
	esac
done
check
case $MODE in
state) state ;;
check)
	if [ $IS = modified ] && [ -z "$EXACT" ]; then say "checks passed: firmware $FIRMWARE; $EARLIER_LINE"
	else say "checks passed: firmware $FIRMWARE; the radio has `name_of $IS`"
	fi
	state ;;
put) put $WANT ;;
esac
exit 0
