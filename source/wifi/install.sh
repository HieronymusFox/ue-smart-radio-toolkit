#!/bin/sh
# Installs the custom Wi-Fi firmware/driver package on a UE Smart Radio or Squeezebox Radio with the AR6002 Wi-Fi
# chip (hardware revision below 9) and kernel 2.6.26.8-rt16: the Logitech firmware 7.4.0 to 7.7.3, the Community
# Firmware 8 and 9, and any other build whose own Wi-Fi scripts are of the shape the package knows. Run on the radio
# as root, from the package folder:
#
#   sh install.sh               check, then install (takes effect at the next reboot)
#   sh install.sh --check       check only, change nothing
#   sh install.sh --uninstall   take the package off, any version of it, and show the radio's own scripts again
#   --force                     with either of the first two or with --uninstall: go on although a script on the radio
#                               was installed by this package and changed since, or the radio's connect action has
#                               lines the package does not know
#
# Exit codes: 0 done (with --check: every check passed); 1 stopped by a check, nothing changed; 2 wrong usage;
# 3 stopped part way through a change: run the same command again.
#
# Everything the package keeps on the radio is in /etc/ar6000 (driver, chip firmware, VERSION, its load script, start
# script, connect action, rejoin helper, guard and a copy of this installer, and in own/ the radio's own start script
# and connect action as they were). Two of the radio's scripts are covered by the package's copies, both in /etc:
# /etc/init.d/wlan and /etc/network/wpa_action. One marked block in /etc/init.d/rcS.local runs the guard once per
# boot. /etc/ar6000.custom switches the package on. Nothing is written under /lib: the radio's own load script,
# driver, chip firmware and tools stay as the firmware has them. The kernel, the flash partitions and the boot
# loader are never written.
# The copy of this script kept on the radio, /etc/ar6000/install.sh, serves --check and --uninstall.
# AR6K_TEST_ROOT and AR6K_TEST_UNION are for tests on another computer only: a folder that stands in for the
# radio's /, and a command told when a file was taken out of the writable layer.

R=${AR6K_TEST_ROOT:-}
PKG=`cd "$(dirname "$0")" && pwd`
# the package's files, and copies of the radio's own scripts that earlier versions replaced
SRC=$PKG/install/etc/ar6000
STK=$PKG/install/stock
ONRADIO=""
if [ ! -d "$SRC" ]; then
	# the copy kept on the radio: the files beside it are the installed ones
	SRC=$PKG
	ONRADIO=1
fi
HOME_DIR=$R/etc/ar6000
ETC=$R/etc
LIB=$R/lib/atheros
STORE=$R/mnt/storage
# where versions up to 2.2.1.377 kept their files
OLD=$LIB/custom
OLD_HLP_FILE=$ETC/wifi-unhold.sh
ACT=$ETC/network/wpa_action
WLAN=$ETC/init.d/wlan
RCL=$ETC/init.d/rcS.local
FLAG=$ETC/ar6000.custom
DATA_FILES="ar6000.ko athwlan.bin VERSION wlan.known action.known"
SCRIPT_FILES="loadAR6000l.sh wpa_action wlan wifi-unhold.sh guard.sh"
# the package's description for the UE Smart Radio Toolkit (from 2.2.1.381_hf), at the top of the package: kept in
# /etc/ar6000 beside the copy of this installer, so that the Toolkit can tell what is installed; removed with it
DESC_FILES="package.ini state.sh"
CHIP_REV2=0x20000188
MARK="custom firmware/driver package"
# md5 of the Community Firmware 9.0.2 start script, which the package's start script is made from
STOCK_WLAN_902=44d9b02f2d63b151682de7e5381f8932
# the firmware builds the package's files were checked against on a computer (for messages only: what the package
# does on a radio is decided from the radio itself, see install/etc/ar6000/guard.sh)
CHECKED="7.4.0 r7790|7.4.1 r7915|7.4.2 r8423|7.5.0 r8673|7.5.3 r9283|7.5.3 r9377|7.5.4 r9408|7.6.2 r9545|7.7.0 r9546|7.7.1 r9557|7.7.2 r9663|7.7.3 r16676|8.0.1 r16924|8.5.0 r16962|8.5.3 r16974|9.0.1 r17084|9.0.2 r17124|9.0.2 r17146|9.0.2 r17157|9.0.2 r17160"
# md5 of the files earlier versions of this package installed (up to 2.2.1.377, in /lib/atheros and /etc)
OLD_LOAD="aec8b0826e28e1b565700d29f56f8db1 0b2c1b851dcd2f54dd03a94ff4bdacf5 6b369f57a5b7d5793986db8f73740ba7 1234140fd7d1aeb82b753673a325b5db d5950c07d69f91177209bd782fd53a71 cf27aa508e480e077eca4edf50b42727 b42812e5decf921c206c58670786648a 9c4be10c8057bc678e4cb421bda06509 2d4b760c1e0f4a833b0ebd8292844281"
OLD_ACT="0849b908d4536f9dee67dfc7dde5d639 405ccf27199a689a57ac369c4f09a7a5 77dfdc65848782daa2bd2d9e2252d9ec 3284632784e6e6bbacd093cbbfc01a71 bd8eaf77c9189fad0cab4c674482b258 59c85d9a0b2f48b7fc71ef7d7d038594"
OLD_WLAN="11172270029eb3484fa937c2e9e4aa1b 1459a268bb31c71ca3e58bbd621a4107 01d80b638840a46d2c6a67e989c79f6f e9bf55a134ddc35eec0073db254ccdb2 014e7f6c95b9e80380ea747137fbb724 5c9ede8306f0e4fbefe6752f13142271 dafb251c04ea3684ab8f937ba7e21c7e"
OLD_HLP="c7924dc91b5fe5a36eec8df62726a447 6f8dff920cdb139a3e43768e5109bc03 7c37b0c9f20b5367997a6131482ee846 3cb413a2b8cb3c2c14efce0ca43b741a a307e2c8f2ff136ccee7be57bb350f3d 5fc76819fbd14da0189038db41e59f89 b1fa952797e8b2f615d91a88ccc9c7f9"
FORCE=""
ASSUME=""

say() { echo "$*"; }
stop() { echo "STOPPED: $*"; echo "Nothing was changed."; exit 1; }
fail() { echo "FAILED: $*"; echo "The change stopped part way: run the same command again."; exit 3; }
usage() { say "usage: sh install.sh [--check] [--force]  |  sh install.sh --uninstall [--force]"; exit 2; }

md5() { md5sum "$1" 2>/dev/null | cut -c1-32; }

same() {
	# both files exist and have the same md5
	s1=`md5 "$1"`
	s2=`md5 "$2"`
	[ -n "$s1" ] && [ "$s1" = "$s2" ]
}

want_md5() {
	# the md5 VERSION gives for a file name
	sed -n "s|^[a-z]* *[^ ]*/$1 *\([0-9a-f]\{32\}\).*|\1|p" "$SRC/VERSION"
}

# the md5 of the radio's own load script the package's load script is made from (VERSION, radio-load)
radio_load() { sed -n 's|^radio-load  *\([0-9a-f]*\).*|\1|p' "$SRC/VERSION" | tr '\n' ' '; }

in_list() { case " $2 " in *" $1 "*) return 0 ;; esac; return 1; }

fwline() { sed -n 1p $ETC/squeezeos.version 2>/dev/null; }

stock_wlan() {
	# the Community Firmware 9.0.2 start script: the package's start script without the lines it adds (each added
	# block lies between a ">>> $MARK" and a "<<< $MARK" line); checked against its md5 before any use
	sed '/# >>> custom firmware.driver package/,/# <<< custom firmware.driver package/d' "$SRC/wlan"
}

guard() {
	# the package's guard (install/etc/ar6000/guard.sh) with the package's files, told which md5 earlier versions had
	# and (ASSUME) that the install puts the radio's own load script back first
	AR6K_PKG=$SRC AR6K_EARLIER="$OLD_ACT $OLD_WLAN" AR6K_ASSUME_LOAD=$ASSUME sh "$SRC/guard.sh" "$@"
}

size_kb() {
	# a file's size in KB, rounded up to whole 4 KB blocks; 0 when it does not exist
	if [ -f "$1" ]; then
		b=`wc -c < "$1"`
		expr \( $b + 4095 \) / 4096 \* 4
	else
		echo 0
	fi
}

free_kb() {
	# KB free on the file system that holds $1 (the device name may sit on a line of its own)
	df -k "$1" 2>/dev/null | awk 'NR > 1 { l = l " " $0 } END { n = split(l, f); if (n >= 6) print f[n - 2] }'
}

add_need() {
	# $1 a file to be written, $2 the file it replaces (may not exist): what it adds, and the largest single copy
	n=`size_kb "$1"`
	o=`size_kb "$2"`
	need=`expr $need + $n - $o`
	if [ $n -gt $peak ]; then peak=$n; fi
}

kind_of() {
	# what a script on the radio is, by this package's records: this (this version's), earlier (an earlier version's),
	# changed (this package's, edited since), other, missing.  $1 file, $2 this version's md5, $3 earlier md5s
	if [ ! -f "$1" ]; then echo missing; return; fi
	k=`md5 "$1"`
	if [ "$k" = "$2" ]; then echo this
	elif in_list "$k" "$3"; then echo earlier
	elif grep -q "$MARK" "$1"; then echo changed
	else echo other
	fi
}

put() {
	# $1 source, $2 destination, $3 mode: copied beside the destination, checked, then renamed into place,
	# so a file is never half written
	cp "$1" "$2.new" && chmod $3 "$2.new" && same "$2.new" "$1" && mv "$2.new" "$2" || fail "could not write $2"
}

place() {
	# $1 file name, $2 mode: the package's file into /etc/ar6000. A file already there and right is left; the same
	# file kept by an earlier version in /lib/atheros/custom is moved over; else it is copied.
	if same $HOME_DIR/$1 "$SRC/$1"; then return 0; fi
	if same $OLD/$1 "$SRC/$1" && mv $OLD/$1 $HOME_DIR/$1 2>/dev/null; then
		chmod $2 $HOME_DIR/$1
		return 0
	fi
	put "$SRC/$1" $HOME_DIR/$1 $2
}

uncover() {
	# $1 a path below /: the copy in the radio's writable layer removed, so that the firmware's own file shows again
	# (as a firmware update does it). Only a copy that is the file in use. 0 when one was removed.
	[ -f $STORE$1 ] && same $STORE$1 $R$1 || return 1
	rm -f $STORE$1 || return 1
	sync
	if [ -n "$AR6K_TEST_UNION" ]; then $AR6K_TEST_UNION "$R" "$1"; fi
	return 0
}

take_away() {
	# One of the radio's scripts that a version of this package covers is given back to the firmware.
	# $1 the script, $2 its path below /, $3 a kept copy of the radio's own (may be empty or missing), $4 its name in
	# messages, $5 this version's md5, $6 the md5 of earlier versions'.  Sets TOOK to what was done.
	# The package's copy is taken out of the writable layer, so that the firmware's own file shows (and a later
	# firmware's own is not covered). When a kept copy differs from the file that shows, it was the user's own and is
	# put back. When the firmware's file does not show at once, the kept copy is written; without one the firmware's
	# own shows after the next restart.
	TOOK="not this package's; left as it is"
	case `kind_of $1 "$5" "$6"` in
	missing) TOOK="not on the radio"; return 0 ;;
	other) return 0 ;;
	esac
	gone=""
	if uncover $2; then gone=1; fi
	case `kind_of $1 "$5" "$6"` in
	other)
		if [ -n "$3" ] && [ -f "$3" ] && ! same "$3" $1; then
			put "$3" $1 755
			TOOK="your own file put back from the kept copy (md5 `md5 $1`)"
		else
			TOOK="the firmware's own file shows again (md5 `md5 $1`)"
		fi ;;
	missing)
		if [ -n "$3" ] && [ -f "$3" ]; then
			put "$3" $1 755
			TOOK="put back from the kept copy (md5 `md5 $1`)"
		else
			TOOK="removed; the firmware has no such file"
		fi ;;
	*)
		if [ -n "$3" ] && [ -f "$3" ]; then
			put "$3" $1 755
			same $1 "$3" || fail "$1 does not match $3 after copying"
			TOOK="put back from the kept copy (md5 `md5 $1`)"
		elif [ -n "$gone" ]; then
			TOOK="taken out of the writable layer; the firmware's own file shows after the next restart"
		else
			fail "the package's $4 $1 could not be taken out of the radio's writable layer ($STORE$2), and no copy of the radio's own was kept"
		fi ;;
	esac
	return 0
}

own_copy() {
	# the kept copy of the radio's own script $1 (wlan or wpa_action) that belongs to the firmware now running:
	# this version's /etc/ar6000/own/<name>, or the one an earlier version kept in /lib/atheros/custom
	if [ -f $HOME_DIR/own/$1 ] && [ "`cat $HOME_DIR/own/$1.of 2>/dev/null`" = "`fwline`" ]; then
		echo $HOME_DIR/own/$1
	elif [ -f $OLD/$1.stock ]; then
		echo $OLD/$1.stock
	fi
}

RCL_TEXT="after a firmware update the package's guard looks at the new firmware and puts the package's start script back (see the package README)"
RCL_LINE='[ -x /etc/ar6000/guard.sh ] && /etc/ar6000/guard.sh boot > /dev/null 2>&1 &'

rcl_has() { [ -f $RCL ] && grep -q "^# >>> $MARK" $RCL; }

rcl_block() {
	# $1: text added to the opening line
	echo "# >>> $MARK$1: $RCL_TEXT"
	echo "$RCL_LINE"
	echo "# <<< $MARK"
}

rcl_add() {
	# the guard's line in /etc/init.d/rcS.local, which the radio runs at the end of every boot when it is executable:
	# appended as a marked block (after the first line when the file leaves early with exit or exec), or the file made
	if rcl_has; then return 0; fi
	if [ -f $RCL ]; then
		# written beside the file, with the file's mode, then renamed into place
		if grep -q '^[[:space:]]*exit' $RCL || grep -q '^[[:space:]]*exec ' $RCL; then
			{ sed -n 1p $RCL; rcl_block ""; sed 1d $RCL; } > $RCL.new || fail "could not write $RCL"
		else
			{ cat $RCL; [ -z "`tail -c 1 $RCL`" ] || echo; rcl_block ""; } > $RCL.new || fail "could not write $RCL"
		fi
		if [ -x $RCL ]; then chmod 755 $RCL.new; fi
		mv $RCL.new $RCL || fail "could not write $RCL"
		[ -x $RCL ] || say "note: $RCL is not executable, so the radio does not run it; the package does not return by itself after a firmware update until it is (chmod 755 $RCL)"
	else
		{ echo "#!/bin/sh"; rcl_block " (this file was made by the package)"; } > $RCL.new && chmod 755 $RCL.new && mv $RCL.new $RCL || fail "could not write $RCL"
	fi
	sync
	rcl_has || fail "could not write the package's block into $RCL"
}

rcl_remove() {
	# the marked block taken out; the file removed when the package made it and nothing else is in it
	rcl_has || return 0
	made=""
	if grep -q "^# >>> $MARK (this file was made by the package)" $RCL; then made=1; fi
	sed '/^# >>> custom firmware.driver package/,/^# <<< custom firmware.driver package/d' $RCL > $RCL.new || fail "could not write $RCL"
	if [ -n "$made" ] && [ -z "`sed -e 1d -e '/^[[:space:]]*$/d' $RCL.new`" ]; then
		rm -f $RCL.new $RCL
	else
		if [ -x $RCL ]; then chmod 755 $RCL.new; fi
		mv $RCL.new $RCL || fail "could not write $RCL"
	fi
	sync
	if rcl_has; then fail "could not remove the package's block from $RCL"; fi
}

check_files() {
	# the package's files, whole
	for f in $DATA_FILES $SCRIPT_FILES; do
		[ -f "$SRC/$f" ] || stop "missing from the package: $f"
	done
	for f in ar6000.ko athwlan.bin wlan.known action.known $SCRIPT_FILES; do
		[ -n "`want_md5 $f`" ] && [ "`md5 $SRC/$f`" = "`want_md5 $f`" ] || stop "$f does not match its checksum in VERSION"
	done
	[ "`stock_wlan | md5sum | cut -c1-32`" = "$STOCK_WLAN_902" ] || stop "the package's start script without its added lines is not the Community Firmware 9.0.2 file"
	[ -n "`radio_load`" ] || stop "VERSION does not name the radio's own load script (radio-load)"
}

check() {
	[ "`id -u`" = "0" ] || stop "run as root"
	[ -d $LIB ] || stop "$LIB not found: not a radio with the AR6002 Wi-Fi chip"
	check_files
	[ -f "$PKG/install.sh" ] || stop "missing from the package: install.sh"
	for f in $DESC_FILES; do
		[ -f "$PKG/$f" ] || stop "missing from the package: $f"
	done
	osv=`fwline`
	# the radio's own load script: the package never changes it, and its load script is made from it. One that an
	# earlier version put there is given back to the radio first.
	PLAN_LOAD=none
	LOAD_SRC=""
	lm=`md5 $LIB/loadAR6000l.sh`
	if in_list "$lm" "`radio_load`"; then
		:
	else
		case `kind_of $LIB/loadAR6000l.sh none "$OLD_LOAD"` in
		earlier)
			say "load script: /lib/atheros/loadAR6000l.sh is from an earlier version of this package (which replaced the radio's own); the radio's own is put back" ;;
		changed)
			[ -n "$FORCE" ] || stop "$LIB/loadAR6000l.sh was installed by an earlier version of this package and has been changed since (md5 $lm). Run with --force to put the radio's own back in its place"
			say "warning: $LIB/loadAR6000l.sh changed since an earlier version of this package installed it; the radio's own is put back (--force)" ;;
		missing)
			stop "$LIB/loadAR6000l.sh not found: not a firmware this package knows" ;;
		*)
			stop "$LIB/loadAR6000l.sh (md5 $lm) is neither the radio's own load script as this package knows it nor one an earlier version of this package installed. The package's load script is made from the radio's own and would never be used here" ;;
		esac
		PLAN_LOAD=restore
		if [ -f $OLD/loadAR6000l.sh.stock ] && in_list "`md5 $OLD/loadAR6000l.sh.stock`" "`radio_load`"; then
			LOAD_SRC=$OLD/loadAR6000l.sh.stock
		elif in_list "`md5 $STK/loadAR6000l.sh`" "`radio_load`"; then
			LOAD_SRC=$STK/loadAR6000l.sh
		else
			stop "missing or damaged in the package: install/stock/loadAR6000l.sh (needed to put the radio's own load script back)"
		fi
	fi
	# the two scripts the package covers: one this package installed and that was changed since is replaced only
	# with --force
	for n in wpa_action wlan; do
		if [ $n = wlan ]; then f=$WLAN; old=$OLD_WLAN; else f=$ACT; old=$OLD_ACT; fi
		tm=`want_md5 $n`
		k=`kind_of $f "$tm" "$old"`
		if [ $k = changed ] && [ "`md5 $f`" != "`md5 $HOME_DIR/wlan.cover`" ]; then
			[ -n "$FORCE" ] || stop "$f was installed by this package and has been changed since (md5 `md5 $f`). Run with --force to replace it"
			say "warning: $f changed since this package installed it; replaced (--force)"
		fi
	done
	# what the radio is, and whether its own scripts can be covered: the guard's judgment, from the radio itself
	if [ $PLAN_LOAD = restore ]; then ASSUME=1; else ASSUME=""; fi
	verdict=`guard judge ${FORCE:+force}`
	if [ $? -ne 0 ]; then
		why=`echo "$verdict" | sed -n 's/^not for this radio: //p' | sed -n 1p`
		stop "${why:-the package's guard could not judge this radio}"
	fi
	echo "$verdict"
	# the chip, when the Wi-Fi driver is running: the custom firmware is for the AR6002 revision 2 only
	chip="not read (Wi-Fi is not running; the load script checks the chip at every start and uses the stock set on any other)"
	if [ -d $R/sys/class/net/eth1 ] && [ -f $LIB/bmiloader ]; then
		info=`$LIB/bmiloader -i eth1 --timeout=2 --quiet --info 2>/dev/null`
		ttype=`echo "$info" | sed -n 's/^TARGET_TYPE=//p'`
		tver=`echo "$info" | sed -n 's/^TARGET_VERSION=//p'`
		if [ -n "$ttype" ] && [ -n "$tver" ]; then
			[ "$ttype" = "AR6002" ] && [ "$tver" = "$CHIP_REV2" ] || stop "the Wi-Fi chip is $ttype $tver; the custom firmware is for the AR6002 revision 2 ($CHIP_REV2)"
			chip="$ttype $tver"
		else
			chip="not read (the Wi-Fi driver did not answer; the load script checks the chip at every start)"
		fi
	fi
	# the earlier versions' rejoin helper, /etc/wifi-unhold.sh (this version's is in /etc/ar6000)
	PLAN_HLP=none
	case `kind_of $OLD_HLP_FILE none "$OLD_HLP"` in
	missing) ;;
	earlier)
		PLAN_HLP=remove
		say "rejoin helper: $OLD_HLP_FILE is an earlier version of this package's; it is removed (this version's is /etc/ar6000/wifi-unhold.sh)" ;;
	changed)
		[ -n "$FORCE" ] || stop "$OLD_HLP_FILE was installed by an earlier version of this package and has been changed since (md5 `md5 $OLD_HLP_FILE`). Run with --force to remove it"
		PLAN_HLP=remove
		say "warning: $OLD_HLP_FILE changed since an earlier version of this package installed it; removed (--force)" ;;
	*)
		say "note: $OLD_HLP_FILE is not this package's; it is left as it is (this version's rejoin helper is /etc/ar6000/wifi-unhold.sh)" ;;
	esac
	if [ -f $ETC/ar6000.nounhold ]; then
		say "note: /etc/ar6000.nounhold exists: the rejoin helper is installed but not started (rm /etc/ar6000.nounhold to start it)"
	fi
	# space in /etc: what the new files add (a replaced file counts by the difference; a file moved over from an
	# earlier version's folder adds nothing), the largest single copy (each file is written beside the one it
	# replaces, then renamed) and 64 KB to spare
	need=0
	peak=0
	for f in $DATA_FILES $SCRIPT_FILES; do
		if same $OLD/$f "$SRC/$f" && [ ! -f $HOME_DIR/$f ]; then continue; fi
		add_need "$SRC/$f" $HOME_DIR/$f
	done
	add_need "$PKG/install.sh" $HOME_DIR/install.sh
	for f in $DESC_FILES; do add_need "$PKG/$f" $HOME_DIR/$f; done
	add_need "$SRC/wlan" ""
	add_need "$SRC/wpa_action" ""
	if [ $need -lt 0 ]; then need=0; fi
	total=`expr $need + $peak + 64`
	free=`free_kb $ETC`
	[ -n "$free" ] || stop "the free space on the radio could not be read (df)"
	[ $free -ge $total ] || stop "not enough space on the radio: ${free} KB free, ${total} KB needed"
	# what is installed now, and settings that change what starts
	if [ -f $HOME_DIR/VERSION ]; then
		say "installed now: `sed -n 1p $HOME_DIR/VERSION`"
	elif [ -f $OLD/VERSION ]; then
		say "installed now: `sed -n 1p $OLD/VERSION` (in /lib/atheros/custom; its files are moved to /etc/ar6000)"
	fi
	if [ -f $ETC/ar6000.boots ]; then
		say "note: the start counter /etc/ar6000.boots is `cat $ETC/ar6000.boots`; installing clears it"
	fi
	if [ -f $ETC/ar6000.stock ]; then
		say "NOTE: /etc/ar6000.stock exists: the radio keeps using its stock driver and firmware until it is removed (rm /etc/ar6000.stock)"
	fi
	if ! echo "$osv" | grep -q -E "^($CHECKED)"; then
		say "note: firmware \"$osv\" is not one of the builds this package's files were checked against; it is accepted because its kernel release, load script, start script and connect action are what the package knows. If this kernel does not accept the package's driver, the radio's own driver and firmware are used and the log says so"
	fi
	say "checks passed: firmware $osv, kernel `uname -r`, chip $chip, files match VERSION, ${free} KB free, ${total} KB needed"
	say "package: `sed -n 1p "$SRC/VERSION"`"
}

check_installed() {
	# --check from the copy kept on the radio: the installed files, and what the guard says of the radio now
	[ "`id -u`" = "0" ] || stop "run as root"
	check_files
	say "installed: `sed -n 1p $HOME_DIR/VERSION`; files match VERSION"
	if [ -f $FLAG ]; then say "switched on (/etc/ar6000.custom exists)"; else say "switched off (/etc/ar6000.custom does not exist)"; fi
	[ ! -f $ETC/ar6000.stock ] || say "NOTE: /etc/ar6000.stock exists: the radio keeps using its stock driver and firmware"
	why=`guard gate`
	if [ -n "$why" ]; then
		say "the package's driver is not loaded on this radio as it is now: $why"
	else
		say "the package is for this radio as it is now (firmware `fwline`, kernel `uname -r`)"
	fi
	[ ! -s $R/tmp/ar6000.guard ] || say "the guard at this boot: `cat $R/tmp/ar6000.guard`"
	[ ! -s $R/tmp/ar6000.set ] || say "loaded at the last Wi-Fi start: `cut -d' ' -f1 $R/tmp/ar6000.set` set"
}

install_pkg() {
	[ -z "$ONRADIO" ] || stop "this is the copy of the installer kept on the radio; it serves --check and --uninstall. To install, run install.sh from the package folder"
	check
	# the package is off while its files change, and on again once all are in place and checked
	rm -f $FLAG
	sync
	[ ! -f $FLAG ] || fail "could not remove $FLAG"
	mkdir -p $HOME_DIR || fail "could not create $HOME_DIR"
	for f in $DATA_FILES; do place $f 644; done
	for f in $SCRIPT_FILES; do place $f 755; done
	put "$PKG/install.sh" $HOME_DIR/install.sh 755
	for f in $DESC_FILES; do put "$PKG/$f" $HOME_DIR/$f 644; done
	sync
	for f in $DATA_FILES $SCRIPT_FILES; do
		same $HOME_DIR/$f "$SRC/$f" || fail "$HOME_DIR/$f does not match the package after copying"
	done
	for f in $DESC_FILES; do
		same $HOME_DIR/$f "$PKG/$f" || fail "$HOME_DIR/$f does not match the package after copying"
	done
	# an earlier version's load script in /lib: the radio's own back in its place (without /etc/ar6000.custom both
	# load the radio's own driver and firmware)
	if [ $PLAN_LOAD = restore ]; then
		# taken out of the writable layer, so that the firmware's own file shows; written from the kept copy when it
		# does not show at once
		uncover /lib/atheros/loadAR6000l.sh
		in_list "`md5 $LIB/loadAR6000l.sh`" "`radio_load`" || put $LOAD_SRC $LIB/loadAR6000l.sh 755
		in_list "`md5 $LIB/loadAR6000l.sh`" "`radio_load`" || fail "$LIB/loadAR6000l.sh is not the radio's own load script after copying"
		say "load script: the radio's own /lib/atheros/loadAR6000l.sh is back (md5 `md5 $LIB/loadAR6000l.sh`)"
	fi
	# the radio's own start script and connect action as an earlier version kept them: carried over as this version's
	# kept copies
	for n in wlan wpa_action; do
		if [ -f $OLD/$n.stock ] && [ -z "`own_copy $n | grep /own/`" ]; then
			mkdir -p $HOME_DIR/own || fail "could not create $HOME_DIR/own"
			rm -f $HOME_DIR/own/$n.of
			put $OLD/$n.stock $HOME_DIR/own/$n 755
			fwline > $HOME_DIR/own/$n.of || fail "could not write $HOME_DIR/own/$n.of"
		fi
	done
	# the two scripts covered: the guard keeps the radio's own and places the package's (the connect action first)
	verdict=`AR6K_PKG=$HOME_DIR AR6K_EARLIER="$OLD_ACT $OLD_WLAN" sh $HOME_DIR/guard.sh arm ${FORCE:+force}`
	rc=$?
	[ $rc -eq 0 ] || fail "the package's start script and connect action could not be put in place (`echo "$verdict" | tail -n 1`)"
	# a start script of this package's that a firmware update set aside
	if [ -f $WLAN.preupgrade ] && grep -q "$MARK" $WLAN.preupgrade; then rm -f $WLAN.preupgrade; fi
	# what is left of an earlier version
	if [ $PLAN_HLP = remove ]; then
		if [ -f $OLD/wifi-unhold.sh.own ]; then
			put $OLD/wifi-unhold.sh.own $OLD_HLP_FILE 755
			say "rejoin helper: your own $OLD_HLP_FILE is put back from the kept copy"
		else
			rm -f $OLD_HLP_FILE
			[ ! -f $OLD_HLP_FILE ] || fail "could not remove $OLD_HLP_FILE"
		fi
	fi
	if [ -d $OLD ]; then
		rm -rf $OLD
		[ ! -e $OLD ] || fail "could not remove $OLD"
		say "moved from /lib/atheros/custom to /etc/ar6000; /lib/atheros/custom is removed"
	fi
	rcl_add
	rm -f $ETC/ar6000.boots $HOME_DIR/refused
	touch $FLAG
	sync
	[ -f $FLAG ] || fail "could not write $FLAG"
	[ ! -f $ETC/ar6000.boots ] || fail "could not remove $ETC/ar6000.boots"
	say "installed and checked; the start counter is cleared; it starts at the next reboot (type: reboot)"
	if [ -f $ETC/ar6000.stock ]; then
		say "NOTE: /etc/ar6000.stock exists, so the radio will keep using its stock driver and firmware. To use this package: rm /etc/ar6000.stock, then reboot"
	else
		say "after the reboot, cat /tmp/fw_in_use shows /etc/ar6000/athwlan.bin"
	fi
}

uninstall_pkg() {
	[ "`id -u`" = "0" ] || stop "run as root"
	[ -d $LIB ] || stop "$LIB not found"
	this_wlan=`want_md5 wlan`
	this_act=`want_md5 wpa_action`
	# a start script made from the firmware's own (its calls of the load script changed) is this package's too
	if [ -f $HOME_DIR/wlan.cover ]; then OLD_WLAN="$OLD_WLAN `md5 $HOME_DIR/wlan.cover`"; fi
	kw=`kind_of $WLAN "$this_wlan" "$OLD_WLAN"`
	ka=`kind_of $ACT "$this_act" "$OLD_ACT"`
	kl=`kind_of $LIB/loadAR6000l.sh none "$OLD_LOAD"`
	kh=`kind_of $OLD_HLP_FILE none "$OLD_HLP"`
	covered=""
	case "$kw $ka" in *this*|*earlier*|*changed*) covered=1 ;; esac
	case "$kl" in earlier|changed) covered=1 ;; esac
	case "$kh" in earlier|changed) covered=1 ;; esac
	if [ -z "$covered" ] && [ ! -d $HOME_DIR ] && [ ! -d $OLD ] && ! rcl_has && [ ! -f $FLAG ] && [ ! -f $ETC/ar6000.boots ] && [ ! -f $ETC/ar6000.nofollow ] && [ ! -f $ETC/ar6000.stock ] && [ ! -f $ETC/ar6000.nounhold ]; then
		say "the package is not installed; nothing to remove"
		exit 0
	fi
	# everything needed is checked before anything changes
	LOAD_SRC=""
	case $kl in
	earlier|changed)
		if [ -f $OLD/loadAR6000l.sh.stock ]; then
			in_list "`md5 $OLD/loadAR6000l.sh.stock`" "`radio_load`" || [ -n "$FORCE" ] || stop "$OLD/loadAR6000l.sh.stock is not the radio's own load script as this package knows it (md5 `md5 $OLD/loadAR6000l.sh.stock`): remove it and run again (the package's copy is then used), or run with --force to put it back as it is"
			LOAD_SRC=$OLD/loadAR6000l.sh.stock
		elif [ -z "$ONRADIO" ] && in_list "`md5 $STK/loadAR6000l.sh`" "`radio_load`"; then
			LOAD_SRC=$STK/loadAR6000l.sh
		fi ;;
	esac
	# stock from the next start on, whatever happens after this line
	rm -f $FLAG
	sync
	[ ! -f $FLAG ] || fail "could not remove $FLAG"
	take_away $ACT /etc/network/wpa_action "`own_copy wpa_action`" "connect action" "$this_act" "$OLD_ACT"
	aw=$TOOK
	# the start script before the helper, so that no start runs the package's start script without its helper
	take_away $WLAN /etc/init.d/wlan "`own_copy wlan`" "start script" "$this_wlan" "$OLD_WLAN"
	ww=$TOOK
	# what an earlier version left: its load script in /lib, its helper in /etc
	take_away $LIB/loadAR6000l.sh /lib/atheros/loadAR6000l.sh "$LOAD_SRC" "load script" none "$OLD_LOAD"
	lw=$TOOK
	case $kl in other) lw="the radio's own; this version never changes it" ;; esac
	hw="not on the radio"
	case $kh in
	earlier|changed)
		if [ -f $OLD/wifi-unhold.sh.own ]; then
			put $OLD/wifi-unhold.sh.own $OLD_HLP_FILE 755
			hw="your own put back from the kept copy"
		else
			rm -f $OLD_HLP_FILE
			[ ! -f $OLD_HLP_FILE ] || fail "could not remove $OLD_HLP_FILE"
			hw="removed"
		fi ;;
	other) hw="not this package's; left as it is" ;;
	esac
	rcl_remove
	sync
	if [ -f $WLAN.preupgrade ] && grep -q "$MARK" $WLAN.preupgrade; then rm -f $WLAN.preupgrade; fi
	# what an interrupted run of this installer may have left beside the files it writes
	rm -f $WLAN.new $ACT.new $RCL.new $LIB/loadAR6000l.sh.new $OLD_HLP_FILE.new
	rm -f $ETC/ar6000.boots $ETC/ar6000.nofollow $ETC/ar6000.stock $ETC/ar6000.nounhold $ETC/wifi-last
	rm -rf $OLD
	[ ! -e $OLD ] || fail "could not remove $OLD"
	rm -rf $HOME_DIR
	sync
	[ ! -e $HOME_DIR ] || fail "could not remove $HOME_DIR"
	say "connect action /etc/network/wpa_action: $aw"
	say "start script /etc/init.d/wlan: $ww"
	say "load script /lib/atheros/loadAR6000l.sh: $lw"
	say "rejoin helper /etc/wifi-unhold.sh of earlier versions: $hw"
	say "removed /etc/ar6000, the package's block in /etc/init.d/rcS.local, /etc/ar6000.custom, .boots, .nofollow, .stock and .nounhold, and /etc/wifi-last; the radio loads its own driver and firmware, without the rejoin helper, at the next reboot (type: reboot)"
	say "this script never changes the kernel: a kernel flashed by hand stays until the stock kernel is flashed back"
}

MODE=install
for a in "$@"; do
	case "$a" in
		--check) [ $MODE = install ] || usage; MODE=check ;;
		--uninstall) [ $MODE = install ] || usage; MODE=uninstall ;;
		--force) FORCE=1 ;;
		*) usage ;;
	esac
done
case $MODE in
	check) if [ -n "$ONRADIO" ]; then check_installed; else check; fi ;;
	uninstall) uninstall_pkg ;;
	*) install_pkg ;;
esac
exit 0
