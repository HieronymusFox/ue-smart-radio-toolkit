#!/bin/sh
# Fail-open early boot activation of the existing, validated sbdata volume.
# This script never creates, formats, resizes, renames, or removes a UBI volume.
#
# Boot guard:
#  - $COUNT holds how many starts in a row bound the volume's applet tree and did
#    not live $GUARD_WAIT seconds with the interface running. At 3 this script
#    removes the file and fails open once, so the stock applets start.
#  - $MARK holds the firmware line the applet tree was made under. A different
#    running firmware fails open, so an old tree is not put over a new firmware.
#  - After the applet bind, each file listed in $MOUNT/firmware/<running build>/.binds
#    is bound over the firmware's file of the same path, only when the tree's mark and
#    that folder's .firmware both name the running build; a bind that fails is dropped
#    alone and the firmware's own file is used. Binds live in RAM: a start without
#    them is plain firmware.

ROOT=${SB_STORAGE_ROOT:-}
test -n "$ROOT" || PATH=/sbin:/bin:/usr/sbin:/usr/bin
MODULE=$ROOT/etc/standalonebase/sbubifs-authorized.ko
HELPER=$ROOT/etc/standalonebase/sb-storage-helper
test -f "$MODULE" || MODULE=$ROOT/mnt/storage/sbubifs-authorized.ko
test -x "$HELPER" || HELPER=$ROOT/usr/share/jive/applets/StandaloneBase/sb-storage-helper
VOLUME=$ROOT/sys/class/ubi/ubi0_5
# the volume is known by its name; it has number 5 unless something else had that number when it was made
for v in "$ROOT"/sys/class/ubi/ubi0_*; do
    name=
    test -r "$v/name" && read -r name <"$v/name"
    test "$name" = sbdata && VOLUME=$v
done
NODE=/dev/${VOLUME##*/}
MOUNT=$ROOT/mnt/sbdata
SOURCE=$MOUNT/applets
TARGET=$ROOT/usr/share/jive/applets
MOUNTS=$ROOT/proc/mounts
FILESYSTEMS=$ROOT/proc/filesystems
REBOOT_MARKER=$ROOT/mnt/storage/standalonebase/extended-storage-reboot-required
COUNT=$ROOT/etc/standalonebase/boot-unfinished
MARK=$SOURCE/.firmware
PIDFILE=$ROOT/var/run/squeezeplay.pid
GUARD_WAIT=${SB_BOOT_GUARD_WAIT:-120}
ALSA=$ROOT/usr/bin/jive_alsa
ALSA_STOCK=$ROOT/etc/standalonebase/jive_alsa.stock
ALSA_STOCK_MD5=a8fcbd1e60f368fc0f09b2d21845d5bd
ALSA_OFF=$ROOT/etc/standalonebase/jive_alsa.off
TRASH=$MOUNT/.standaloneradioapps-trash

log() {
    echo "StandaloneBase Extended Storage: $*" >&2
    if test -z "$ROOT" && command -v logger >/dev/null 2>&1; then
        logger -t standalonebase-storage "$*" || true
    fi
}

mounted_at() {
    awk -v target="$1" '$2 == target { found=1 } END { exit !found }' "$MOUNTS" 2>/dev/null
}

cleanup() {
    test "${BIND_CREATED:-0}" = 1 && umount "$TARGET" 2>/dev/null || true
    test "${MOUNT_CREATED:-0}" = 1 && umount "$MOUNT" 2>/dev/null || true
    test "${MODULE_LOADED:-0}" = 1 && rmmod sbubifs 2>/dev/null || true
}

fail_open() {
    log "activation skipped: $*"
    # A start that ends on the stock applets is not an unfinished start with the volume.
    test "${COUNTED:-0}" = 1 && rm -f "$COUNT" 2>/dev/null && sync
    cleanup
    exit 0
}

# Puts the firmware's own audio program (jive_alsa) back from the kept copy.
# Only a copy whose md5 is the stock one is used, and the swap is a rename.
md5_of() {
    md5sum "$1" 2>/dev/null | cut -d' ' -f1
}

alsa_to_stock() {
    test "$(md5_of "$ALSA_STOCK")" = "$ALSA_STOCK_MD5" || return 1
    test "$(md5_of "$ALSA")" = "$ALSA_STOCK_MD5" && return 1
    cp "$ALSA_STOCK" "$ALSA.stock-new" 2>/dev/null &&
        chmod 755 "$ALSA.stock-new" &&
        test "$(md5_of "$ALSA.stock-new")" = "$ALSA_STOCK_MD5" &&
        mv -f "$ALSA.stock-new" "$ALSA" && sync && return 0
    rm -f "$ALSA.stock-new" 2>/dev/null
    return 1
}

log "activation started: checking existing volume and boot prerequisites"
test -r "$VOLUME/name" || fail_open "there is no volume named sbdata"
test "$(cat "$VOLUME/name" 2>/dev/null)" = sbdata || fail_open "there is no volume named sbdata"
test "$(cat "$VOLUME/type" 2>/dev/null)" = dynamic || fail_open "sbdata is not dynamic"
test "$(cat "$VOLUME/corrupted" 2>/dev/null)" = 0 || fail_open "sbdata is corrupt or unreadable"
test "$(cat "$VOLUME/upd_marker" 2>/dev/null)" = 0 || fail_open "sbdata update marker is set"

volume_mount() {
    awk -v target="$1" -v kind="$2" -v node="$NODE" '
        $2 == target && ($1 == "ubi0:sbdata" || $1 == node) && $3 == kind { ok=1 }
        END { exit !ok }' "$MOUNTS" 2>/dev/null
}

# ubifs is present on legacy kernels too. The per-volume BDI name is evidence
# of the multi-mount fix; a verified existing second native mount also proves it.
if volume_mount "$MOUNT" sbubifs; then
    KIND=sbubifs
elif volume_mount "$MOUNT" ubifs || {
    test -d "$ROOT/sys/class/bdi/ubifs_0_2" &&
    grep -q '^[[:space:]]*nodev[[:space:]]*ubifs$' "$FILESYSTEMS";
}; then
    KIND=ubifs
else
    KIND=sbubifs
fi
if mounted_at "$MOUNT" && ! volume_mount "$MOUNT" "$KIND"; then
    fail_open "mountpoint occupied by a different filesystem or volume"
fi
if ! mounted_at "$MOUNT" && awk -v target="$MOUNT" -v node="$NODE" '
    ($1 == "ubi0:sbdata" || $1 == node) && $2 != target {found=1}
    END {exit !found}' "$MOUNTS"; then
    fail_open "sbdata is already mounted elsewhere"
fi
if test "$KIND" = sbubifs && ! volume_mount "$MOUNT" sbubifs; then
    # Never try this old module on an unknown firmware/kernel ABI. Native
    # capability takes precedence, and a native mount failure never falls back.
    # The module takes volume 5 only.
    test "$NODE" = /dev/ubi0_5 || fail_open "the legacy driver needs the volume to have number 5"
    case $(sed -n '1p' "$ROOT/etc/squeezeos.version" 2>/dev/null) in
        '7.7.2 r9663'|'7.7.3 r16676'|'9.0.1 r17084'|'9.0.2 r17146') ;;
        *) fail_open "legacy driver compatibility is not established for this firmware" ;;
    esac
    test "$(cat "$ROOT/proc/sys/kernel/osrelease" 2>/dev/null)" = 2.6.26.8-rt16 || fail_open "legacy kernel is incompatible"
    grep -Eq 'Hardware[[:space:]]*:[[:space:]]*(Baby|Logitech MX25 Baby Board)' "$ROOT/proc/cpuinfo" || fail_open "legacy hardware is incompatible"
    test -x "$HELPER" || fail_open "module verifier is missing"
    test -f "$MODULE" || fail_open "authorized module is missing"
    "$HELPER" verify-module "$MODULE" >/dev/null 2>&1 || fail_open "authorized module identity mismatch"
    if ! grep -q '^[[:space:]]*nodev[[:space:]]*sbubifs$' "$FILESYSTEMS" 2>/dev/null; then
        log "loading authorized legacy storage driver"
        insmod "$MODULE" >/dev/null 2>&1 || fail_open "sbubifs module load failed"
        MODULE_LOADED=1
    fi
    grep -q '^[[:space:]]*nodev[[:space:]]*sbubifs$' "$FILESYSTEMS" || fail_open "sbubifs did not register"
fi

# Boot guard, part 1: count this start before the mount, the first step that could hang.
if ! mounted_at "$TARGET"; then
    n=$(sed -n '1p' "$COUNT" 2>/dev/null)
    case $n in ''|*[!0-9]*|????*) n=0 ;; esac
    # After two unfinished starts the firmware's own audio program runs again.
    if test "$n" -ge 2 && alsa_to_stock; then
        log "boot guard: $n unfinished starts; patched jive_alsa replaced by the firmware's"
    fi
    if test "$n" -ge 3; then
        rm -f "$COUNT" 2>/dev/null && sync
        fail_open "boot guard: $n starts in a row with the volume did not complete; stock applets for this start"
    fi
    if echo $((n + 1)) >"$COUNT" 2>/dev/null; then
        COUNTED=1
        sync
    else
        log "boot guard: the count cannot be written; continuing without it"
    fi
fi

if ! mounted_at "$MOUNT"; then
    log "mounting existing sbdata volume"
    mkdir -p "$MOUNT" || fail_open "cannot create mount point"
    mount -t "$KIND" ubi0:sbdata "$MOUNT" || fail_open "sbdata mount failed ($KIND); no format attempted"
    MOUNT_CREATED=1
fi
volume_mount "$MOUNT" "$KIND" || fail_open "sbdata mount verification failed"

# Crash reports are kept (in shell: this sb-storage-helper has no archive-crashlogs verb). The firmware's
# CrashLog applet deletes /root/crashlog.* about 30 s into the boot; this runs first, once the volume is mounted
# and verified. Each report is copied to /mnt/sbdata/crashlogs/<number>-<name> (the number counts arrivals, so
# the order does not depend on the clock), checked by md5, and only then removed from /root. The newest
# $CRASH_KEEP are kept. Any failure leaves the report in /root and the boot goes on.
CRASH_SOURCE=$ROOT/root
CRASH_DIR=$MOUNT/crashlogs
CRASH_KEEP=10

keep_crashlogs() {
    found=0
    for f in "$CRASH_SOURCE"/crashlog.*; do
        test -f "$f" && ! test -L "$f" && found=1 && break
    done
    test "$found" = 1 || return 0
    test -L "$CRASH_DIR" && return 1
    mkdir -p "$CRASH_DIR" 2>/dev/null && test -d "$CRASH_DIR" || return 1
    chmod 700 "$CRASH_DIR" 2>/dev/null
    rm -f "$CRASH_DIR"/*.part 2>/dev/null
    n=$(ls "$CRASH_DIR" 2>/dev/null | grep '^[0-9][0-9]*-crashlog\.' | cut -d- -f1 | sort -n | sed -n '$p' | sed 's/^0*//')
    n=${n:-0}
    bad=0
    for f in "$CRASH_SOURCE"/crashlog.*; do
        test -f "$f" && ! test -L "$f" || continue
        case ${f##*/} in *[!A-Za-z0-9._-]*) bad=$((bad + 1)); continue ;; esac
        n=$((n + 1))
        dest=$CRASH_DIR/$(printf '%06d' "$n")-${f##*/}
        sum=$(md5_of "$f")
        if test -n "$sum" && cp -p "$f" "$dest.part" 2>/dev/null &&
            test "$(md5_of "$dest.part")" = "$sum" && mv -f "$dest.part" "$dest" 2>/dev/null && sync &&
            rm -f "$f" 2>/dev/null; then
            log "crash report kept: $dest"
        else
            rm -f "$dest.part" 2>/dev/null
            bad=$((bad + 1))
        fi
    done
    ls "$CRASH_DIR" 2>/dev/null | grep '^[0-9][0-9]*-crashlog\.' | sort -rn | sed "1,${CRASH_KEEP}d" |
        while read -r old; do rm -f "$CRASH_DIR/$old"; done
    sync
    test "$bad" = 0
}
( keep_crashlogs ) </dev/null || log "crash reports: one or more left in /root; continuing"

test -d "$SOURCE" || fail_open "migrated applet tree is absent"
test -d "$SOURCE/AboutJive" -o -d "$SOURCE/SetupAppletInstaller" || fail_open "core applet sentinel is absent"
test -d "$SOURCE/StandaloneBase" || fail_open "StandaloneBase sentinel is absent"
test -d "$TARGET" || fail_open "stock applet tree is absent"

# Boot guard, part 2: the tree must belong to the running firmware.
if test -f "$MARK"; then
    made=$(sed -n '1p' "$MARK" 2>/dev/null)
    running=$(sed -n '1p' "$ROOT/etc/squeezeos.version" 2>/dev/null)
    test "$made" = "$running" || fail_open "boot guard: applet tree was made under firmware '$made', this is '$running'"
else
    log "boot guard: the applet tree has no firmware mark; not compared"
fi

if ! mounted_at "$TARGET"; then
    log "activating extended applet tree with bind mount"
    mount -o bind "$SOURCE" "$TARGET" >/dev/null 2>&1 || fail_open "applet bind mount failed"
    BIND_CREATED=1
fi
volume_mount "$TARGET" "$KIND" || fail_open "applet bind verification failed"
if test -z "$ROOT"; then
    test "$SOURCE" -ef "$TARGET" || fail_open "applet bind points at a different directory"
fi
test -d "$TARGET/StandaloneBase" || fail_open "post-bind StandaloneBase check failed"

# Files that replace firmware files: one bind each, only for the build they were made for.
# Nothing after this point fails the start: a bind that fails is dropped alone and the firmware's own file is used.
running=$(sed -n '1p' "$ROOT/etc/squeezeos.version" 2>/dev/null)
FWFILES=$MOUNT/firmware/$(echo "$running" | tr ' ' '_')
if test -f "$FWFILES/.binds"; then
    if test -z "$running" || test "$(sed -n '1p' "$MARK" 2>/dev/null)" != "$running" ||
        test "$(sed -n '1p' "$FWFILES/.firmware" 2>/dev/null)" != "$running"; then
        log "firmware files: not made for '$running'; none laid over"
    else
        bound=0
        dropped=0
        while read -r rel; do
            case $rel in ''|/*|*..*) continue ;; esac
            dst=$ROOT/$rel
            if test "$rel" = usr/bin/jive_alsa && { test "${n:-0}" -ge 2 || test -e "$ALSA_OFF"; }; then
                log "firmware files: jive_alsa left to the firmware's own (unfinished starts, or it did not run)"
                continue
            fi
            if mounted_at "$dst"; then
                bound=$((bound + 1))
                continue
            fi
            if test -f "$FWFILES/$rel" && test -f "$dst" && mount -o bind "$FWFILES/$rel" "$dst" >/dev/null 2>&1 &&
                mounted_at "$dst"; then
                bound=$((bound + 1))
                test "$rel" = usr/bin/jive_alsa && ALSA_BOUND=1
            else
                mounted_at "$dst" && umount "$dst" 2>/dev/null
                dropped=$((dropped + 1))
                log "firmware files: $rel not laid over (bind failed); the firmware's own is used"
            fi
        done <"$FWFILES/.binds"
        log "firmware files: $bound laid over, $dropped dropped"
    fi
fi
# an applet tree or firmware folder an install set aside: removed once the new one is in use, in the background
if test -d "$TRASH"; then
    ( rm -rf "$TRASH" ) </dev/null >/dev/null 2>&1 &
fi

rm -f "$REBOOT_MARKER" 2>/dev/null || true
log "activation complete"

# Boot guard, part 3: a start that lives $GUARD_WAIT seconds with the interface running is a good one.
if test "${COUNTED:-0}" = 1; then
    (
        sleep "$GUARD_WAIT"
        pid=$(cat "$PIDFILE" 2>/dev/null)
        test -n "$pid" && kill -0 "$pid" 2>/dev/null && rm -f "$COUNT" && sync
        # the interface can run without sound: a patched audio program that is not running is taken away too
        if test -z "$ROOT" && ! pidof jive_alsa >/dev/null 2>&1 && alsa_to_stock; then
            logger -t standalonebase-storage "boot guard: patched jive_alsa not running; replaced by the firmware's for the next start"
        fi
        # our jive_alsa bound over the firmware's but not running: not bound again from the next start
        if test -z "$ROOT" && test "${ALSA_BOUND:-0}" = 1 && ! pidof jive_alsa >/dev/null 2>&1; then
            : >"$ALSA_OFF" && sync
            logger -t standalonebase-storage "boot guard: our jive_alsa not running; the firmware's is used from the next start"
        fi
    ) </dev/null >/dev/null 2>&1 &
fi
exit 0
