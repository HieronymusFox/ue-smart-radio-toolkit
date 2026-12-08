# state.sh - what the radio has of the Wi-Fi package, for the UE Smart Radio Toolkit: read-only, run by the radio's sh from standard input; prints key=value lines and ends with 0
# fits and why: whether the package is made for this radio, by the rules and in the words the Toolkit used before
# packages described themselves (radiolink lib.rs, wifi_package_fits): the model, the hardware revision below 9, not
# firmware 10 and later, the kernel release the driver is built for. installed: the bare version of the package on the
# radio (in /etc/ar6000 from 2.2.1.378_hf, in /lib/atheros/custom before). status: only the three sentences the
# Toolkit's Wi-Fi card showed for a package that is installed but not in use (main.rs, rows_of). Nothing is written.
# AR6K_TEST_ROOT is for tests on another computer only: a folder that stands in for the radio's /.

R=${AR6K_TEST_ROOT:-}
TAB=`printf '\t'`

trim() { sed -e "s/^[ $TAB]*//" -e "s/[ $TAB]*\$//"; }

# the first line of a key's value, as the Toolkit read it
model=`grep -i '^Hardware' $R/proc/cpuinfo 2>/dev/null | cut -d: -f2- | sed -n 1p | trim`
rev=`grep -i '^Revision' $R/proc/cpuinfo 2>/dev/null | cut -d: -f2- | sed -n 1p | trim`
firmware=`head -n 1 $R/etc/squeezeos.version 2>/dev/null | trim`
kernel=`uname -r 2>/dev/null | sed -n 1p | trim`

# the hardware revision, a hexadecimal number ("0007"); empty when it cannot be read
hw=""
h=$rev
while [ "${h#0x}" != "$h" ]; do h=${h#0x}; done
h=${h#+}
case "$h" in
"" | *[!0-9a-fA-F]*) ;;
*)
	n=`echo "$h" | sed 's/^0*//'`
	if [ -z "$n" ]; then hw=0
	elif [ ${#n} -le 8 ]; then hw=$((0x$n))
	fi ;;
esac

# the first number of the firmware version, as the radio's own start-up reads it, without leading zeros ("" for 0);
# "-" when it is not a number
major=`echo "$firmware" | cut -d. -f1 | trim`
major=${major#+}
case "$major" in
"" | *[!0-9]*) major="-" ;;
*) major=`echo "$major" | sed 's/^0*//'` ;;
esac

why=""
case "$model" in
*Baby*) ;;
*) why="This device is not a UE Smart Radio or Squeezebox Radio." ;;
esac
if [ -z "$why" ]; then
	if [ -z "$hw" ]; then why="Couldn't tell which radio this is."
	elif [ $hw -ge 9 ]; then why="Not for this radio's newer Wi-Fi chip."
	fi
fi
if [ -z "$why" ]; then
	if [ "$major" = "-" ]; then why="The Toolkit could not read this radio's firmware version."
	elif [ ${#major} -ge 2 ]; then why="Not for the UE Smart Radio firmware. It needs Logitech 7 or Community Firmware."
	fi
fi
if [ -z "$why" ] && [ "$kernel" != "2.6.26.8-rt16" ]; then
	why="Not for this radio's system software."
fi

# the package's version line, the bare number ("package 2.2.1.381_hf (the custom ...)" gives 2.2.1.381_hf)
line=`{ head -n 1 $R/etc/ar6000/VERSION || head -n 1 $R/lib/atheros/custom/VERSION; } 2>/dev/null | trim`
while [ "${line#package }" != "$line" ]; do line=${line#package }; done
installed=`echo "$line" | awk '{ print $1 }'`

if [ -z "$why" ]; then
	echo "fits=yes"
else
	echo "fits=no"
	echo "why=$why"
fi
echo "installed=$installed"
if [ -z "$why" ] && [ -n "$installed" ]; then
	guard=`head -n 1 $R/tmp/ar6000.guard 2>/dev/null | trim`
	gate=`head -n 1 $R/tmp/ar6000.gate 2>/dev/null | trim`
	if [ ! -e $R/etc/ar6000.custom ]; then
		echo "status=Version $installed is on this radio but switched off."
	else
		case "$guard" in
		returns*) echo "status=Version $installed comes back at the next restart." ;;
		waiting*) echo "status=Version $installed is installed but not running. The radio is using its own Wi-Fi." ;;
		*) if [ -n "$gate" ]; then echo "status=Version $installed is installed but not running. The radio is using its own Wi-Fi."; fi ;;
		esac
	fi
fi
exit 0
