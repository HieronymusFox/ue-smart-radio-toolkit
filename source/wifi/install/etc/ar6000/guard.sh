#!/bin/sh
# guard.sh - the guard of the custom firmware/driver package: decides from what the radio is, never from a list of
# firmware versions, whether the package may run, and keeps the package's two script copies (/etc/init.d/wlan and
# /etc/network/wpa_action) in place or takes them away. Installed as /etc/ar6000/guard.sh.
#
#   guard.sh gate          prints why the package must not load on this radio (nothing: it may); the load script asks
#                          at every Wi-Fi start
#   guard.sh start         from the load script, before the gate: after a firmware change the package's copies are
#                          taken away, so that the new firmware's own scripts show
#   guard.sh boot          once per boot, from /etc/init.d/rcS.local: looks at a new firmware's own scripts and puts
#                          the package's copies back when they can be covered (the package then runs from the next
#                          restart); writes what it found to /tmp/ar6000.guard
#   guard.sh judge         prints what "arm" would do; changes nothing (the installer's --check)
#   guard.sh arm [force]   keeps the firmware's own two scripts in /etc/ar6000/own and places the package's copies
#   guard.sh settings      after the radio's own load script ran in place of the package's: the package's scan setting
#   guard.sh helper-start, helper-stop     the rejoin helper /etc/ar6000/wifi-unhold.sh
#
# What the radio must be for the package to run (see the package README): kernel release as in VERSION; hardware
# revision below 9 (the AR6002 chip); not the UE Smart Radio firmware (version 10 and later); the radio's own
# /lib/atheros/loadAR6000l.sh the file the package's load script is made from, with the chip tools beside it; the
# package's driver and chip firmware whole; and the firmware's own start script and connect action of a shape the
# package can cover. A start script made only of lines the package knows (wlan.known) is covered by the package's
# start script; one with other lines is kept whole, with only its calls of the load script changed.
# /etc/ar6000/armed names the firmware (the first line of /etc/squeezeos.version) whose scripts were looked at and
# covered; any other firmware is looked at again before the package runs on it.
# AR6K_TEST_ROOT, AR6K_TEST_UNION and AR6K_PKG are for the installer and for tests on another computer: a folder
# standing in for the radio's /, a command told when a file was taken out of the writable layer, and the folder
# holding the package's files (the installer's --check reads them from the package before anything is copied).

R=${AR6K_TEST_ROOT:-}
D=${AR6K_PKG:-$R/etc/ar6000}
HOME_DIR=$R/etc/ar6000
ETC=$R/etc
LIB=$R/lib/atheros
STORE=$R/mnt/storage
WLAN=$ETC/init.d/wlan
ACT=$ETC/network/wpa_action
FLAG=$ETC/ar6000.custom
ARMED=$HOME_DIR/armed
OWN=$HOME_DIR/own
COVER=$HOME_DIR/wlan.cover
STATE=$R/tmp/ar6000.guard
LOGGER=$R/usr/bin/logger
MARK="custom firmware/driver package"
PATCHED="$MARK: made from this firmware's own start script"

md5() { md5sum "$1" 2>/dev/null | cut -c1-32; }
log() { $LOGGER "wlan: guard: $*"; }
say() { echo "$*"; }
fwline() { sed -n 1p $ETC/squeezeos.version 2>/dev/null; }
# a value of VERSION by its first word (kernel, radio-load), and the md5 VERSION gives for a file name
ver() { sed -n "s|^$1  *\([^ ]*\).*|\1|p" $D/VERSION 2>/dev/null; }
want_md5() { sed -n "s|^[a-z]* *[^ ]*/$1 *\([0-9a-f]\{32\}\).*|\1|p" $D/VERSION 2>/dev/null; }

# Why the package is not for this radio, from the radio itself; nothing when it is
static_why() {
	k=`uname -r`
	[ "$k" = "`ver kernel`" ] || { echo "the kernel is $k (the driver is built for `ver kernel`)"; return; }
	hw=`grep Revision $R/proc/cpuinfo 2>/dev/null | cut -f2 -d" "`
	hw=`expr "$hw" + 0 2>/dev/null`
	[ -n "$hw" ] || { echo "the hardware revision could not be read from /proc/cpuinfo"; return; }
	[ $hw -lt 9 ] || { echo "hardware revision $hw has the AR6xx3 Wi-Fi chip; the package is for the AR6002 (hardware revision below 9)"; return; }
	fw=`fwline`
	case "$fw" in
		"") echo "/etc/squeezeos.version could not be read"; return ;;
		[1-9][0-9].*) echo "the firmware is $fw: the UE Smart Radio firmware (version 10 and later) is not supported"; return ;;
	esac
	[ -f $LIB/loadAR6000l.sh ] || { echo "the radio has no /lib/atheros/loadAR6000l.sh"; return; }
	m=`md5 $LIB/loadAR6000l.sh`
	# AR6K_ASSUME_LOAD: the installer's --check on a radio where an earlier version replaced the load script
	# (the install puts the radio's own back before anything else)
	case " `ver radio-load | tr '\n' ' '` ${AR6K_ASSUME_LOAD:+$m }" in
		*" $m "*) ;;
		*) echo "the radio's own /lib/atheros/loadAR6000l.sh (md5 $m) is not the file the package's load script is made from"; return ;;
	esac
	for f in bmiloader wmiconfig eeprom.AR6002 data.patch.hw2_0.bin ar6000.ko athwlan.bin; do
		[ -f $LIB/$f ] || { echo "the radio has no /lib/atheros/$f"; return; }
	done
	for f in ar6000.ko athwlan.bin; do
		[ "`md5 $D/$f`" = "`want_md5 $f`" ] && [ -n "`want_md5 $f`" ] || { echo "the package's $f is missing or damaged"; return; }
	done
}

# A script as the lists hold it: no leading or trailing white space, no blank lines, no comment lines
norm() { sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e '/^#/d' -e '/^$/d' "$1"; }

# The lines of script $1 that are not in the list $2
unknown_lines() {
	norm "$1" | awk -v K="$2" 'BEGIN { while ((getline l < K) > 0) k[l] = 1 } !($0 in k) { print }'
}

# What a script on the radio is. $1 the script, $2 the package's copy of it: ours; patched (the cover made from the
# firmware's own start script); package (another version's, or the package's changed since); own; missing
kind() {
	[ -f "$1" ] || { echo missing; return; }
	k=`md5 "$1"`
	if [ "$k" = "`md5 $2`" ]; then echo ours
	elif [ "$1" = "$WLAN" ] && [ "$k" = "`md5 $COVER`" ]; then echo patched
	elif grep -q "$MARK" "$1"; then echo package
	else
		case " $AR6K_EARLIER " in *" $k "*) echo package ;; *) echo own ;; esac
	fi
}

# How a firmware's own start script $1 can be covered: whole (the package's start script does all it does), patch
# (it stays, with its calls of the load script changed), or no:<why>
judge_wlan() {
	if ! grep -q 'loadAR6000l\.sh.*unloadall' "$1" || ! grep -v unloadall "$1" | grep -q '/loadAR6000l\.sh'; then
		echo "no:it does not call loadAR6000l.sh to load and to unload the driver"
		return
	fi
	u=`unknown_lines "$1" $D/wlan.known | sed -n 1p`
	if [ -z "$u" ] && grep -q 'wpa_cli.*-a/etc/network/wpa_action' "$1" && grep -q 'wpa_supplicant ' "$1"; then
		echo whole
		return
	fi
	if make_patch "$1" > $R/tmp/ar6000.patch.$$ 2>/dev/null && sh -n $R/tmp/ar6000.patch.$$ 2>/dev/null; then
		echo "patch:${u:-it starts wpa_supplicant in another way}"
	else
		echo "no:it has lines the package does not know and could not be changed safely: $u"
	fi
	rm -f $R/tmp/ar6000.patch.$$
}

# The firmware's own start script $1 with every call of the load script going to the package's (which runs the
# radio's own when the package is not for the radio or has been removed), and the rejoin helper started and stopped
make_patch() {
	sed -e "1a\\
# $PATCHED; only its calls of loadAR6000l.sh are changed, and two lines start and stop the rejoin helper (see the package README)\\
ar6k_load() { if [ -x /etc/ar6000/loadAR6000l.sh ]; then /etc/ar6000/loadAR6000l.sh \"\$@\"; else \${WORKAREA:-/lib/atheros}/loadAR6000l.sh \"\$@\"; fi; }" \
		-e 's|[^[:space:];&(`]*/loadAR6000l\.sh|ar6k_load|g' \
		-e '/wpa_cli.*-a\/etc\/network\/wpa_action/a\
	[ -x /etc/ar6000/guard.sh ] \&\& /etc/ar6000/guard.sh helper-start' \
		-e '/killall wpa_cli/i\
	[ -x /etc/ar6000/guard.sh ] \&\& /etc/ar6000/guard.sh helper-stop' "$1"
}

# $1 source, $2 destination, $3 mode: written beside the destination, checked, renamed into place
put() {
	cp "$1" "$2.new" && chmod $3 "$2.new" && [ "`md5 $2.new`" = "`md5 $1`" ] && mv "$2.new" "$2"
}

# The firmware's own script $1 kept as /etc/ar6000/own/$2, once per firmware; own/$2.of names the firmware
keep_own() {
	if [ -f $OWN/$2 ] && [ "`cat $OWN/$2.of 2>/dev/null`" = "$cur" ]; then return 0; fi
	rm -f $OWN/$2.of
	cp "$1" $OWN/$2.new && [ "`md5 $OWN/$2.new`" = "`md5 $1`" ] && mv $OWN/$2.new $OWN/$2 && echo "$cur" > $OWN/$2.of
}

# What arming would do, in PLAN_ACT (same, replace, cover, stop) and PLAN_WLAN (same, whole, patch, stop), each said
# in one line. $1 = force: a connect action with lines the package does not know is covered all the same.
# 0: both can be covered; 1: not for this radio.
plan() {
	cur=`fwline`
	PLAN_ACT=stop
	PLAN_WLAN=stop
	why=`static_why`
	if [ -n "$why" ]; then say "not for this radio: $why"; return 1; fi
	case `kind $ACT $D/wpa_action` in
	ours)
		PLAN_ACT=same
		say "connect action: the package's, in place" ;;
	package)
		PLAN_ACT=replace
		say "connect action: another version of this package's; it will be replaced" ;;
	own)
		u=`unknown_lines $ACT $D/action.known | sed -n 1p`
		if [ -z "$u" ]; then
			PLAN_ACT=cover
			say "connect action: the firmware's own, of a shape the package knows; kept as /etc/ar6000/own/wpa_action and covered"
		elif [ "$1" = "force" ]; then
			PLAN_ACT=cover
			say "warning: the connect action has a line the package does not know ($u); kept as /etc/ar6000/own/wpa_action and covered (--force)"
		else
			say "not for this radio: its connect action /etc/network/wpa_action has a line the package does not know: $u"
			return 1
		fi ;;
	*)
		say "not for this radio: it has no /etc/network/wpa_action"
		return 1 ;;
	esac
	kw=`kind $WLAN $D/wlan`
	src=$WLAN
	case $kw in
	ours|patched)
		PLAN_WLAN=same
		say "start script: the package's, in place"
		return 0 ;;
	package)
		# another version of the package's: this version's goes in; the firmware's own, when it was kept for this
		# firmware, decides how
		if [ -f $OWN/wlan ] && [ "`cat $OWN/wlan.of 2>/dev/null`" = "$cur" ]; then
			src=$OWN/wlan
		else
			PLAN_WLAN=whole
			say "start script: another version of this package's; it will be replaced by this version's"
			return 0
		fi ;;
	own) ;;
	*)
		say "not for this radio: it has no /etc/init.d/wlan"
		return 1 ;;
	esac
	j=`judge_wlan $src`
	case "$j" in
	whole)
		PLAN_WLAN=whole
		say "start script: the firmware's own, made only of lines the package knows; kept as /etc/ar6000/own/wlan and covered by the package's start script" ;;
	patch:*)
		PLAN_WLAN=patch
		say "start script: the firmware's own has lines the package does not know (the first: ${j#patch:}); it is kept whole, as /etc/ar6000/own/wlan and in use, with only its calls of the load script changed" ;;
	*)
		say "not for this radio: the start script /etc/init.d/wlan cannot be covered: ${j#no:}"
		return 1 ;;
	esac
	return 0
}

# 0: both scripts covered and /etc/ar6000/armed written; 1: not for this radio; 3: a file could not be written
arm() {
	# A script that is another version of this package's, with no copy of the firmware's own kept for this firmware
	# (as after a firmware update): taken out of the writable layer first, so that the firmware's own can be looked at
	cur=`fwline`
	for n in wlan wpa_action; do
		if [ $n = wlan ]; then f=$WLAN; p=/etc/init.d/wlan; else f=$ACT; p=/etc/network/wpa_action; fi
		if [ "`kind $f $D/$n`" = package ] && ! { [ -f $OWN/$n ] && [ "`cat $OWN/$n.of 2>/dev/null`" = "$cur" ]; }; then
			uncover $p
		fi
	done
	plan "$1" || return 1
	mkdir -p $OWN || return 3
	if [ $PLAN_ACT = cover ]; then keep_own $ACT wpa_action || return 3; fi
	if [ $PLAN_ACT != same ]; then put $D/wpa_action $ACT 755 || return 3; fi
	case $PLAN_WLAN in
	whole)
		if [ $kw = own ]; then keep_own $WLAN wlan || return 3; fi
		put $D/wlan $WLAN 755 || return 3
		rm -f $COVER ;;
	patch)
		if [ $kw = own ]; then keep_own $WLAN wlan || return 3; fi
		make_patch $OWN/wlan > $COVER.new && sh -n $COVER.new && mv $COVER.new $COVER || return 3
		put $COVER $WLAN 755 || return 3 ;;
	esac
	echo "$cur" > $ARMED.new && mv $ARMED.new $ARMED || return 3
	sync
	return 0
}

# The package's copy of $1 (a path below /) taken out of the writable layer, so that the firmware's own file shows
# again, as the firmware's update does it for /etc/init.d/wlan from 9.0.1 on. Only a copy that is the file in use.
uncover() {
	[ -f $STORE$1 ] && [ "`md5 $STORE$1`" = "`md5 $R$1`" ] || return 1
	rm -f $STORE$1 || return 1
	sync
	if [ -n "$AR6K_TEST_UNION" ]; then $AR6K_TEST_UNION "$R" "$1"; fi
	return 0
}

# Steps aside: both copies out of the writable layer. 0 when the start script's copy was taken out.
aside() {
	rm -f $ARMED
	case `kind $ACT $D/wpa_action` in ours) uncover /etc/network/wpa_action ;; esac
	uncover /etc/init.d/wlan
}

case "$1" in
gate)
	why=`static_why`
	if [ -z "$why" ] && [ -f $FLAG ] && [ "`cat $ARMED 2>/dev/null`" != "`fwline`" ]; then
		why="the package has not yet looked at the start script of this firmware (`fwline`)"
	fi
	[ -z "$why" ] || echo "$why"
	;;
start)
	[ -f $FLAG ] || exit 0
	cur=`fwline`
	[ "`cat $ARMED 2>/dev/null`" = "$cur" ] && exit 0
	case `kind $WLAN $D/wlan` in
	ours|patched)
		if aside; then
			log "firmware $cur is new to the package: its copies of the start script and the connect action are taken away, so that the firmware's own show"
		else
			log "firmware $cur is new to the package, and its start script copy could not be taken out of /mnt/storage; the radio's own driver is used"
		fi ;;
	esac
	;;
boot)
	rm -f $STATE
	[ -f $FLAG ] || exit 0
	cur=`fwline`
	kw=`kind $WLAN $D/wlan`
	if [ "`cat $ARMED 2>/dev/null`" = "$cur" ]; then
		case $kw in
		ours|patched) echo "in place" > $STATE ;;
		*)	log "/etc/init.d/wlan is not the package's start script any more; left as it is (install the package again to use it)"
			echo "waiting: /etc/init.d/wlan is not the package's start script any more" > $STATE ;;
		esac
		exit 0
	fi
	case $kw in
	ours|patched)
		# still covering (the firmware's update did not set it aside). With no copy left in the writable layer it was
		# taken out at this boot's Wi-Fi start already, and the firmware's own shows after a restart.
		if [ -f $STORE/etc/init.d/wlan ]; then
			if aside; then
				log "firmware $cur is new to the package: its copies of the start script and the connect action are taken away, so that the firmware's own show"
				kw=`kind $WLAN $D/wlan`
			else
				log "firmware $cur is new to the package, and its start script copy could not be taken out of /mnt/storage"
				echo "waiting: the package's start script could not be taken away to look at the one of firmware $cur" > $STATE
				exit 0
			fi
		elif [ ! -d $STORE/etc ]; then
			log "firmware $cur is new to the package, and the writable layer /mnt/storage is not there to take its start script copy out of"
			echo "waiting: the package's start script could not be taken away to look at the one of firmware $cur" > $STATE
			exit 0
		fi ;;
	esac
	case $kw in
	ours|patched)
		echo "waiting: the start script of firmware $cur shows after the next restart; the package looks at it then" > $STATE ;;
	own)
		msg=`arm`
		rc=$?
		if [ $rc -eq 0 ]; then
			rm -f $ETC/ar6000.boots
			if [ -f $WLAN.preupgrade ] && grep -q "$MARK" $WLAN.preupgrade; then rm -f $WLAN.preupgrade; fi
			sync
			log "firmware $cur: the package's start script is in place again; the package runs from the next restart"
			echo "returns at the next restart (firmware $cur)" > $STATE
		else
			msg=`echo "$msg" | grep "^not for this radio" | sed -n 1p`
			[ -n "$msg" ] || msg="a file could not be written"
			log "firmware $cur: the package stays off: $msg"
			echo "waiting: $msg" > $STATE
		fi ;;
	*)
		log "firmware $cur: /etc/init.d/wlan is neither the firmware's own nor this package's; left as it is"
		echo "waiting: /etc/init.d/wlan is neither the firmware's own nor this package's" > $STATE ;;
	esac
	;;
judge)
	plan "$2"
	exit $?
	;;
arm)
	arm "$2"
	exit $?
	;;
settings)
	# only after a hand-over to the radio's own load script (the package's load script sets it itself otherwise).
	# Passive scanning, as the package's load script has it: off only with activescan=on in /etc/wlan.conf.
	[ -s $R/tmp/ar6000.gate ] || exit 0
	activescan=`sed -n 's/^activescan=//p' $ETC/wlan.conf 2>/dev/null`
	[ "$activescan" = "on" ] && exit 0
	sleep 1
	if $LIB/wmiconfig -i eth1 --scan --pas=120 --scanctrlflags 1 1 0 1 1 1 || { sleep 1; $LIB/wmiconfig -i eth1 --scan --pas=120 --scanctrlflags 1 1 0 1 1 1; }; then
		$LOGGER "wlan: passive scanning (the radio's own driver)"
	else
		$LOGGER "wlan: passive scanning setup failed"
	fi
	;;
helper-start)
	# One helper runs at a time (/var/run/wifi-unhold.pid); /etc/ar6000.nounhold turns it off.
	pid=`cat $R/var/run/wifi-unhold.pid 2>/dev/null`
	case "`tr '\000' ' ' 2>/dev/null < /proc/${pid:-none}/cmdline`" in
	*wifi-unhold*)
		$LOGGER "wlan: the rejoin helper runs already (pid $pid)"
		;;
	*)
		rm -f $R/var/run/wifi-unhold.pid
		if [ -x $HOME_DIR/wifi-unhold.sh ] && [ ! -f $ETC/ar6000.nounhold ]; then
			$HOME_DIR/wifi-unhold.sh eth1 3 > /dev/null 2>&1 &
			echo $! > $R/var/run/wifi-unhold.pid
		fi
		;;
	esac
	;;
helper-stop)
	# before wpa_cli and wpa_supplicant are stopped, so that the helper ends instead of starting itself again
	pid=`cat $R/var/run/wifi-unhold.pid 2>/dev/null`
	case "`tr '\000' ' ' 2>/dev/null < /proc/${pid:-none}/cmdline`" in
	*wifi-unhold*) kill $pid 2>/dev/null ;;
	esac
	rm -f $R/var/run/wifi-unhold.pid
	;;
*)
	echo "usage: guard.sh gate|start|boot|judge [force]|arm [force]|settings|helper-start|helper-stop"
	exit 2
	;;
esac
exit 0
