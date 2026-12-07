# state.sh - what a radio has of Standalone Radio Apps, read only, as key=value lines for the UE Smart Radio Toolkit (sh < state.sh)
# build.py writes the package's version and the firmware it is made for in place of the two @ marks. It reads what the
# Toolkit read itself up to 0.1.44 (apps_fit and the Apps card): the board, the firmware, the kernel, the flash's bad
# blocks and spares, the package's folder /etc/standaloneradioapps (VERSION, the switch "on", own/, remove-volume) and
# the applet tree in use. It prints only fits, why, installed, status, removable, confirm.install (replacing another
# Standalone Base, no argument) and add.install (--accept-bad-blocks, added without a question when the flash has bad
# blocks and spares left), writes nothing, and ends with 0 whether or not the package is installed.
# APPS_TEST_ROOT is for tests on another computer only: a folder that stands in for the radio's /.

R=${APPS_TEST_ROOT:-}
VERSION="1.0.14"
MADE_FOR="9.0.2 r17160"
KERNEL=2.6.26.8-rt16
HOME_DIR=$R/etc/standaloneradioapps
APPLETS=$R/usr/share/jive/applets

trim() { sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }
number() { case "$1" in ''|*[!0-9]*) echo "" ;; *) echo "$1" ;; esac; }

model=`grep -i '^Hardware' $R/proc/cpuinfo 2>/dev/null | cut -d: -f2- | trim`
firmware=`head -n 1 $R/etc/squeezeos.version 2>/dev/null | trim`
kernel=`head -n 1 $R/proc/sys/kernel/osrelease 2>/dev/null | trim`
bad=`cat $R/sys/class/ubi/ubi0/bad_peb_count 2>/dev/null | trim`
bad=`number "$bad"`
spare=`cat $R/sys/class/ubi/ubi0/reserved_for_bad 2>/dev/null | trim`
spare=`number "$spare"`

# whether the package can go on this radio, in the Toolkit's own order and words (apps_fit)
why=""
case "$model" in
	*Baby*)
		if [ "$firmware" != "$MADE_FOR" ]; then
			why="Standalone Radio Apps needs Community Firmware ${MADE_FOR%% *}. Put that firmware on the radio first (Firmware, below)."
		elif [ "$kernel" != "$KERNEL" ]; then
			why="Not for this radio's system software."
		elif [ -n "$bad" ] && [ -n "$spare" ] && [ "$bad" -gt 0 ] && [ "$spare" -eq 0 ]; then
			why="The flash has $bad bad blocks and no spares left. The apps can't go on it."
		fi
		;;
	*) why="This device is not a UE Smart Radio or Squeezebox Radio." ;;
esac
if [ -z "$why" ]; then echo "fits=yes"; else echo "fits=no"; echo "why=$why"; fi

# what is installed: the number in the first line of the package's VERSION ("Standalone Radio Apps 0.1.12 for ...")
line=`head -n 1 $HOME_DIR/VERSION 2>/dev/null | trim`
have=`echo "$line" | awk '$1 == "Standalone" && $2 == "Radio" && $3 == "Apps" && NF >= 4 { print $4 }'`
# the apps in use at this start are the installed package's (apps_started): the tree is laid over the firmware, and its
# package line is the installed one (a new tree is used only from the next start)
started=""
if grep -q " $R/usr/share/jive/applets " $R/proc/mounts 2>/dev/null; then
	running=`head -n 1 $APPLETS/.package 2>/dev/null | trim`
	if [ -z "$running" ] || [ "$running" = "$line" ]; then started=1; fi
fi

if [ -e $HOME_DIR/remove-volume ]; then
	# a full Remove waits for a restart to take the apps volume away: Remove is offered again
	echo "installed="
	echo "removable=yes"
	echo "status=A Remove didn't finish. Press Remove again."
elif [ -n "$have" ]; then
	echo "installed=$have"
	if [ ! -e $HOME_DIR/on ]; then
		echo "status=Version $have is on this radio but switched off."
	elif [ -z "$started" ]; then
		echo "status=Version $have is installed but not running. Restart the radio."
	fi
else
	echo "installed="
	if [ -z "$why" ] && [ -d $HOME_DIR/own ]; then
		# an earlier Remove kept the apps volume and the originals ("Keep my apps and stations")
		echo "status=Your apps and stations are still here. Install $VERSION to bring them back."
	elif [ -z "$why" ] && { [ -e $APPLETS/StandaloneBase ] || [ -L $APPLETS/StandaloneBase ]; }; then
		# a Standalone Base this package did not put there (the author's, or one by hand) is replaced only after the
		# user is told (no argument)
		echo "confirm.install= | Replace Standalone Base? | The apps on this radio will be replaced. Your settings and stations stay."
	fi
fi
# the flash's bad blocks, set aside by the radio, with spares left: the installer is told without a question, as the
# Toolkit told it up to 0.1.44 (with no spares left the package does not fit, above)
if [ -n "$bad" ] && [ -n "$spare" ] && [ "$bad" -gt 0 ] && [ "$spare" -gt 0 ]; then echo "add.install=--accept-bad-blocks"; fi
exit 0
