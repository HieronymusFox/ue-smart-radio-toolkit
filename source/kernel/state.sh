# state.sh - tells the UE Smart Radio Toolkit which of the package's two kernels the radio has; read-only; the Toolkit sends it to the radio's sh on standard input
#
# It prints only these lines and ends with 0:
#   fits=yes, or fits=no with why=<sentence>   whether the kernels are made for this radio and firmware
#   current=<item>                             the radio runs this kernel of the package
#   current=<name> and update=yes              the radio runs an earlier build of the Modified kernel (earlier_*,
#                                              earlier2_* in VERSION): its name without the package's number, and the
#                                              package holds a newer build
#   restart=<item or name>                     this kernel is on the kernel volume and is used after the next restart
#                                              (an earlier build of the Modified kernel by the name without the number);
#                                              said whenever the kernel that runs is not the one the volume holds
#   status=<sentence> and add.install=--accept-unknown
#                                              a kernel that is neither of the two: the card's sentence, and the
#                                              argument the Toolkit adds to the install command without asking
#
# The judgment is the Toolkit's (radiolink kernel.rs, state). Where the package's installer has never run (no volume
# named kernel_prev) the kernel volume is not read at all, since one pass over it took 11 s on a radio that was
# playing: the kernel is judged by the build line of the kernel that runs alone (the Modified kernel's three builds,
# or the Original), and restart= is never said. Where kernel_prev exists, as install.sh --state judges: what the
# kernel volume holds (the package's Modified kernel or one of its earlier builds, or the Original kernel), then
# whether the kernel that runs is that one. The volume is read in one pass, as the Toolkit's own reading does
# (kernel.rs, volume_script): the md5 of its first bytes at the Modified kernel's size, then the md5 of the bytes from
# there to the Original kernel's size, through a device node made in the RAM disk and removed at once; nothing else
# is written.
#
# The values in @...@ are written in by build.py from VERSION and package.ini: VERSION is not on the radio during a
# reading. KERNEL_TEST_ROOT is for tests on another computer only: a folder that stands in for the radio's files.
R=${KERNEL_TEST_ROOT:-}
FIRMWARE='9.0.2 r17160'
SIZE=3183648
MD5='ef8572ce9b8f1293cc6e826f3cc1df8a'
UNAME='#2 PREEMPT RT hf Sun Dec 06 22:17 EST 2026'
EARLIER_MD5='90a28deef3ef6cfa9562e4de96def408'
EARLIER_UNAME='#2 PREEMPT RT Mon Nov 30 16:39:29 EST 2026'
EARLIER2_MD5='07b3c53670c7bd138e075381b8c1f28e'
EARLIER2_UNAME='#2 PREEMPT RT Wed Dec 02 22:40:03 EST 2026'
OWN_HEAD_MD5='1fa7e278693b22ca3ea544483bf399e3'
OWN_TAIL_MD5='7e44c9ae49efc6f640b2e6dcabdea181'
OWN_UNAME='#1 PREEMPT RT Tue Nov 3 12:29:36 EST 2026'
SKIP=777
COUNT=3
FROM=1057
LEN=8184
MOD_NAME='Modified kernel 1.0.7 (2.6.26.8-rt16 hf)'
EARLIER_NAME='Modified kernel (2.6.26.8-rt16 hf)'
ORIG_NAME='Community 9.0.2 kernel (Original)'

if ! grep -q -E 'Hardware[[:space:]]*:[[:space:]]*(Baby|Logitech MX25 Baby Board)' $R/proc/cpuinfo 2>/dev/null; then
	echo "fits=no"
	echo "why=This device is not a UE Smart Radio or Squeezebox Radio."
	exit 0
fi
if [ "`head -1 $R/etc/squeezeos.version 2>/dev/null`" != "$FIRMWARE" ]; then
	echo "fits=no"
	echo "why=These kernels are made for Community Firmware 9.0.2 only."
	exit 0
fi
echo "fits=yes"

# the radio runs a build of the Modified kernel: the package's own by the item's name; an earlier build (earlier_*,
# earlier2_*) by the name without the package's number, and update=yes (the package holds a newer build)
runs_modified() {
	if [ "$RUNS" = modified ] && [ -z "$ON5" ]; then
		echo "current=$MOD_NAME"
	else
		echo "current=$EARLIER_NAME"
		echo "update=yes"
	fi
}

unknown() {
	echo "status=This radio has a kernel unsupported by this toolkit."
	echo "add.install=--accept-unknown"
}

# the kernel that runs, by its build line
if [ -n "$R" ]; then run=`cat $R/test/uname_v`; else run=`uname -v`; fi
RUNS=
if [ "$run" = "$UNAME" ]; then
	RUNS=modified
elif { [ -n "$EARLIER_UNAME" ] && [ "$run" = "$EARLIER_UNAME" ]; } || { [ -n "$EARLIER2_UNAME" ] && [ "$run" = "$EARLIER2_UNAME" ]; }; then
	RUNS=earlier
elif [ "$run" = "$OWN_UNAME" ]; then
	RUNS=original
fi

K=; KO=; KP=
for d in $R/sys/class/ubi/ubi0_*; do
	n=`cat $d/name 2>/dev/null`
	[ "$n" = kernel ] && K=${d##*ubi0_}
	[ "$n" = kernel_prev ] && { KO=yes; KP=${d##*ubi0_}; }
done
# 1.0.7: a kernel volume on number 5, the number Standalone Radio Apps needs for its own volume (an earlier package's
# installer could put one there on a radio without the apps): said as update=yes, since installing the kernel again
# moves it to another number; a Modified kernel is then named without the package's number, as an earlier build is
ON5=
if [ "$K" = 5 ] || [ "$KP" = 5 ]; then ON5=yes; fi
# the Original kernel, running and on its volume
runs_original() {
	echo "current=$ORIG_NAME"
	[ -z "$ON5" ] || echo "update=yes"
}

# the installer has never run here: the build line alone
if [ -z "$KO" ]; then
	case $RUNS in
	modified|earlier) runs_modified ;;
	original) runs_original ;;
	*) unknown ;;
	esac
	exit 0
fi

KM=; KT=
if [ -n "$K" ]; then
	if [ -n "$R" ]; then
		N=$R/dev/vol_$K
	else
		N=/tmp/.kernelpkg_state
		mm=`cat /sys/class/ubi/ubi0_$K/dev`
		rm -f $N
		mknod $N c ${mm%%:*} ${mm##*:} 2>/dev/null || N=
	fi
	if [ -n "$N" ]; then
		KM=`dd if=$N bs=4096 2>/dev/null | head -c $SIZE | md5sum | cut -c1-32`
		KT=`dd if=$N bs=4096 skip=$SKIP count=$COUNT 2>/dev/null | tail -c +$FROM | head -c $LEN | md5sum | cut -c1-32`
		[ -n "$R" ] || rm -f $N
	fi
fi

if [ -z "$KM" ]; then IS=unknown
elif [ "$KM" = "$MD5" ]; then IS=modified
elif [ "$KM" = "$EARLIER_MD5" ] || [ "$KM" = "$EARLIER2_MD5" ]; then IS=earlier
elif [ "$KM" = "$OWN_HEAD_MD5" ] && [ "$KT" = "$OWN_TAIL_MD5" ]; then IS=original
else IS=unknown
fi

# 0.1.5: current= only where the kernel that runs is the one the volume holds (the package's own build, an earlier
# build, or the Original); any other mix is restart= the volume's kernel, as after sh install.sh on a radio that ran
# an earlier build: the volume holds the package's build, the radio runs the earlier one until its restart
case $IS in
modified) if [ "$RUNS" = modified ]; then runs_modified; else echo "restart=$MOD_NAME"; fi ;;
earlier) if [ "$RUNS" = earlier ]; then runs_modified; else echo "restart=$EARLIER_NAME"; fi ;;
original) if [ "$RUNS" = original ]; then runs_original; else echo "restart=$ORIG_NAME"; fi ;;
*) unknown ;;
esac
exit 0
