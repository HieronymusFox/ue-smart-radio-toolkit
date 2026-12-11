#!/bin/sh
# Rejoin helper of the custom firmware/driver package: keeps wpa_supplicant from locking the radio out of its own
# network, shortens the rejoin, and returns the radio to Wi-Fi when the Ethernet cable is pulled.
# 1. This Wi-Fi driver reports a disconnect at the start of every join. After one slow or failed join (a router
#    restart is enough) wpa_supplicant counts those reports as failures, puts the network on a temporary hold and
#    then ends every association the chip makes while the hold lasts. This script listens to wpa_supplicant's
#    events through one long-lived wpa_cli (no polling). When the hold ends an association, or the radio has
#    been unjoined and silent for a few ticks, it clears the hold (DISABLE_NETWORK then ENABLE_NETWORK is what
#    clears it in wpa_supplicant 2.9; ENABLE_NETWORK alone does not) and resets the failure counts (REASSOCIATE).
# 2. After a failed join wpa_supplicant can wait 30 s for a scan-finished signal the driver never sends. After
#    each lift, and on a silent unjoined tick, a scan is asked of the driver, which delivers that signal.
# 3. When Ethernet is the active interface, its link is looked at every second. A link that was up and is gone
#    for two looks (or was never up for ten) switches the radio back to the Wi-Fi network it last used, with the
#    steps the menu's "Choose Network" runs.
# A network switched off on purpose (flag DISABLED, as when the cable is in use) is never enabled by 1 or 2.
# Two ways of working, chosen once from "wpa_cli -v":
#   event  wpa_supplicant 2 and later (Community Firmware 9): as described above.
#   tick   wpa_supplicant before 2 (0.6.9 in the Logitech firmware 7.x), or a version that cannot be read. That
#          wpa_cli does not send its output on at once when it writes into a pipe, and that wpa_supplicant has no
#          temporary hold and none of its events. So no listener runs: joined or not is read with one
#          "wpa_cli status" per tick, a change counts as the join or the disconnect, and commands go out with single
#          wpa_cli calls. 2 and 3 work the same; 1 has nothing to lift there.
# Usage: wifi-unhold.sh [interface] [seconds per tick]     (started and stopped by /etc/ar6000/guard.sh, which
# /etc/init.d/wlan calls). AR6K_TEST_ROOT is for tests on another computer only: a folder standing in for the
# radio's /; it is empty on the radio. UNHOLD_MODE=event or tick sets the way of working by hand.
R=${AR6K_TEST_ROOT:-}
IF=${1:-eth1}
TICK=${2:-3}
QUIET=${QUIET:-2}
IFACES=${IFACES:-$R/etc/network/interfaces}
LAST=${LAST:-$R/etc/wifi-last}
CARRIER=${CARRIER:-$R/sys/class/net/eth0/carrier}
IN=$R/var/run/wifi-unhold.in
OUT=$R/var/run/wifi-unhold.out
RATE=$R/var/run/wifi-unhold.rate
note() { logger -t wifi-unhold "$*"; }

# the name the DHCP requests send: the radio's configured hostname, as /etc/network/wpa_action uses
HNAME=`sed -n '/[^[:space:]]/{s/[[:space:]]*$//;p;q;}' $R/etc/hostname 2>/dev/null`
[ -n "$HNAME" ] || HNAME=`hostname 2>/dev/null`
[ -n "$HNAME" ] || HNAME=SqueezeboxRadio

MODE=${UNHOLD_MODE:-}
if [ -z "$MODE" ]; then
    case "`wpa_cli -v 2>/dev/null | sed -n 1p`" in
        *" v"[2-9]*|*" v"[1-9][0-9]*) MODE=event ;;
        *) MODE=tick ;;
    esac
fi

# one command to wpa_supplicant: through the listener (no new process), or with a wpa_cli call of its own
send() {
    if [ $MODE = event ]; then
        echo "$*" >&3
    else
        wpa_cli -i $IF $* >/dev/null 2>&1
    fi
}

lift() {
    send disable_network $1
    send enable_network $1
    send blacklist clear
    send reassociate
    held=0
    lifted=1
    # the scan-finished signal lets wpa_supplicant make its next attempt now instead of after its 30 s wait
    iwlist $IF scan >/dev/null 2>&1
}

on_wifi() {
    while read a b rest; do
        if [ "$a" = "auto" ] && [ "$b" != "lo" ]; then
            case "$b" in eth1=*) return 0 ;; esac
            return 1
        fi
    done < $IFACES
    return 1
}

to_wifi() {
    ssid=$lastmem
    [ -z "$ssid" ] && ssid=`cat $LAST 2>/dev/null`
    if [ -z "$ssid" ] && [ `wpa_cli -i $IF list_networks | grep -c '^[0-9]'` = 1 ]; then
        ssid=`wpa_cli -i $IF list_networks | grep '^[0-9]' | cut -f2 | tr ' \t' '__'`
    fi
    case "$ssid" in
        ""|*[!A-Za-z0-9_.-]*) note "cable out, but no usable Wi-Fi network name ('$ssid'); left on Ethernet"; return 1 ;;
    esac
    id=`wpa_cli -i $IF list_networks | grep '^[0-9]' | tr ' ' '_' | awk -v s="$ssid" 'BEGIN {FS="\t"} $2==s {print $1; exit}'`
    if [ -z "$id" ] || ! grep -q "^iface $ssid " $IFACES; then
        note "cable out, but '$ssid' is not a saved network; left on Ethernet"; return 1
    fi
    note "cable out: switching to Wi-Fi network $ssid (id $id)"
    $R/sbin/ifdown eth0 -f >/dev/null 2>&1
    awk -v s="$ssid" '/^auto / && $2 != "lo" {next} $1 == "iface" && $2 == s {print "auto eth1=" s} {print}' $IFACES > $IFACES.new && mv $IFACES.new $IFACES
    # ifup in the background: it waits on the address request, and this loop must stay free to act on
    # wpa_supplicant's events while the join is made
    send disconnect
    send select_network $id
    send reassociate
    send save_config
    # ifup (the address request) is started when the join is reported, not now: started before the link exists,
    # the address client sends into nothing and then waits out its own retry timer
    pendingup=$ssid; pend=0
    joined=0; quiet=0; held=0; lifted=0
}

wifi_up() {
    ( $R/sbin/ifup eth1=$pendingup >/dev/null 2>&1 3>&- 4<&- & )
    # ifup's address client (udhcpc -a) is slow to bind; a one-shot request through the same action script sets
    # the address at once, and ifup's client then confirms the same lease and stays as the renewing one.
    ( sleep 1; udhcpc -i $IF -f -n -q -T 1 -t 5 -H "$HNAME" -s /etc/network/udhcpc_action >/dev/null 2>&1 3>&- 4<&- & )
    shots=1; gap=0
    pendingup=
}

setrate() {
    if [ "$1" != "$rate" ]; then rate=$1; echo $rate > $RATE; fi
}

# the join was reported (an event), or was seen at a tick
on_connected() {
    joined=1; held=0; quiet=0
    if [ -n "$pendingup" ]; then
        addrchk=8
        wifi_up
    else
        # First look one second after the join instead of waiting for a tick; the ticks give one more chance.
        addrchk=8; shots=1; gap=0
        ( sleep 1
          case "`ifconfig $IF 2>/dev/null`" in
              *"inet addr:"*) ;;
              *) logger -t wifi-unhold "joined without an address: asked for one"
                 udhcpc -i $IF -f -n -q -T 1 -t 5 -H "$HNAME" -s /etc/network/udhcpc_action ;;
          esac ) >/dev/null 2>&1 3>&- 4<&- &
    fi
    if [ $lifted = 1 ]; then
        # When the chip made this join on its own, wpa_supplicant still has a scan pending and a request
        # to reassociate, and would re-make the link when the scan's 30 s wait runs out. Finishing the
        # scan now gets that over within a couple of seconds of the join.
        lifted=0
        iwlist $IF scan >/dev/null 2>&1
    fi
}

rm -f $IN $OUT
WPID=
if [ $MODE = event ]; then
    mkfifo $IN $OUT
    wpa_cli -i $IF < $IN > $OUT 2>/dev/null &
    WPID=$!
    exec 3> $IN
    exec 4< $OUT
else
    mkfifo $OUT
fi
rate=
setrate $TICK
( while true; do read t < $RATE; sleep ${t:-$TICK}; echo TICK; done > $OUT ) &
TPID=$!
[ $MODE = event ] || exec 4< $OUT
trap 'kill $WPID $TPID 2>/dev/null; rm -f $IN $OUT $RATE; exit 0' TERM INT
note "started ($MODE)"

joined=0
case "`wpa_cli -i $IF status 2>/dev/null`" in *wpa_state=COMPLETED*) joined=1 ;; esac
quiet=0
out=0
seen=0
pendingup=
pend=0
held=0
heldid=0
lifted=0
addrchk=0
shots=0
gap=0
lastmem=`cat $LAST 2>/dev/null`
# A join made before this script started (this package's driver joins 1.5 s after the Wi-Fi start, before
# /etc/init.d/wlan starts this script) sent its CONNECTED event to nobody here: the address is looked at now, as
# after a join (the renewing client is started by /etc/network/wpa_action)
if [ $joined = 1 ]; then
    # the join's action may also have come before wpa_cli -a listened: run it (it renews, or starts the client)
    $R/etc/network/wpa_action $IF CONNECTED 3>&- 4<&-
    addrchk=8; shots=1; gap=0
    ( sleep 1
      case "`ifconfig $IF 2>/dev/null`" in
          *"inet addr:"*) ;;
          *) logger -t wifi-unhold "joined before the start, without an address: asked for one"
             udhcpc -i $IF -f -n -q -T 1 -t 5 -H "$HNAME" -s /etc/network/udhcpc_action ;;
      esac ) >/dev/null 2>&1 3>&- 4<&- &
fi
while read line <&4; do
    case "$line" in
        TICK)
            if [ $MODE = event ] && ! kill -0 $WPID 2>/dev/null; then
                # the listener is gone: start over under the same process id
                kill $TPID 2>/dev/null
                exec 3>&- 4<&-
                exec /bin/sh $0 $IF $TICK
            fi
            active=
            while read a b rest; do
                if [ "$a" = "auto" ] && [ "$b" != "lo" ]; then active=$b; break; fi
            done < $IFACES
            case "$active" in
                eth0)
                    # on Ethernet the cable is looked at every second
                    setrate 1
                    c=
                    read c < $CARRIER 2>/dev/null
                    # not 1: no link, or the interface not up at all (the file then cannot be read)
                    if [ "$c" = "1" ]; then seen=1; out=0; else out=`expr $out + 1`; fi
                    # a link that was up and is gone for two looks: the cable was pulled. A link never seen
                    # gets ten looks, so that choosing Ethernet in the menu has time to bring its link up.
                    if { [ $seen = 1 ] && [ $out -ge 2 ]; } || [ $out -ge 10 ]; then
                        out=0; seen=0
                        to_wifi
                    fi
                    continue ;;
                eth1=*)
                    setrate $TICK
                    out=0; seen=0
                    if [ $MODE = tick ]; then
                        # no listener: joined or not is read now, and a change is the join or the disconnect
                        case "`wpa_cli -i $IF status 2>/dev/null`" in
                            *wpa_state=COMPLETED*) [ $joined = 1 ] || on_connected ;;
                            *wpa_state=ASSOCIAT*|*HANDSHAKE*) joined=0; quiet=0 ;;
                            *) if [ $joined = 1 ]; then joined=0; quiet=0; fi ;;
                        esac
                    fi
                    if [ -n "$pendingup" ]; then
                        # no join reported for five ticks after a switch: bring the interface up regardless
                        pend=`expr $pend + 1`
                        [ $pend -ge 5 ] && wifi_up
                    fi
                    now=${active#eth1=}
                    if [ "$now" != "$lastmem" ]; then echo "$now" > $LAST; lastmem=$now; fi ;;
                *) continue ;;
            esac
            if [ $joined = 1 ]; then
                # For eight ticks after a join: if the interface has no address (the regular client's renewal
                # failed and it cleared it, as after an access point restart), ask for one at once, twice at most,
                # two ticks apart. An interface that kept its address is left alone: a request would clear a good
                # address first.
                if [ $addrchk -gt 0 ]; then
                    addrchk=`expr $addrchk - 1`
                    gap=`expr $gap + 1`
                    case "`ifconfig $IF 2>/dev/null`" in
                        *"inet addr:"*) ;;
                        *)
                            if [ $shots -lt 2 ] && [ $gap -ge 2 ]; then
                                shots=`expr $shots + 1`; gap=0
                                ( udhcpc -i $IF -f -n -q -T 1 -t 5 -H "$HNAME" -s /etc/network/udhcpc_action >/dev/null 2>&1 3>&- 4<&- & )
                                note "joined without an address: asked for one"
                            fi ;;
                    esac
                fi
                continue
            fi
            quiet=`expr $quiet + 1`
            [ $quiet -lt $QUIET ] && continue
            quiet=0
            case "`wpa_cli -i $IF status 2>/dev/null`" in
                *wpa_state=COMPLETED*) [ $MODE = tick ] && on_connected; joined=1; continue ;;
                *HANDSHAKE*) continue ;;
            esac
            nets=`wpa_cli -i $IF list_networks 2>/dev/null | grep '^[0-9]' | grep -v '\[DISABLED\]'`
            [ -z "$nets" ] && continue
            id=`echo "$nets" | grep 'TEMP-DISABLED' | cut -f1 | head -1`
            if [ -n "$id" ]; then
                note "not joined and silent: lifting the hold on network $id, scan asked"
                lift $id
            else
                note "not joined and silent: scan asked"
                iwlist $IF scan >/dev/null 2>&1
            fi
            ;;
        *CTRL-EVENT-SSID-TEMP-DISABLED*)
            # Not lifted here: a lift makes wpa_supplicant send a new join command, which restarts the join the
            # chip is still making. The hold is lifted when it ends an association (below) or on a silent tick.
            heldid=${line##*TEMP-DISABLED id=}
            heldid=${heldid%% *}
            held=1; quiet=0
            ;;
        *CTRL-EVENT-SSID-REENABLED*) held=0; quiet=0 ;;
        *CTRL-EVENT-CONNECTED*) on_connected ;;
        *CTRL-EVENT-DISCONNECTED*locally_generated=1*)
            joined=0; quiet=0
            if [ $held = 1 ] && on_wifi; then
                # the hold has just ended an association: the access point is there and the chip is idle
                note "the hold ended an association: lifting it on network $heldid, scan asked"
                lift $heldid
            fi
            ;;
        *CTRL-EVENT-DISCONNECTED*) joined=0; quiet=0 ;;
        *CTRL-EVENT-*|*"Trying to associate"*|*"Associated with"*) quiet=0 ;;
    esac
done
kill $WPID $TPID 2>/dev/null
rm -f $IN $OUT
