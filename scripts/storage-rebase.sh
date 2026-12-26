#!/bin/sh
# storage-rebase.sh - after a firmware update: puts the running firmware's applets into the applet tree on the sbdata volume, keeps every applet that is not the firmware's, and rewrites the tree's firmware mark
#
#   storage-rebase.sh check     what would be done; nothing is written
#   storage-rebase.sh backup    the volume's applet tree as a tar on standard output; nothing is written
#   storage-rebase.sh apply     does it; then reboot
#
# It runs only on a start from the stock applets (the boot guard in storage-boot.sh makes such a start when
# the tree's mark names another firmware). A folder is the firmware's when the firmware image itself has it;
# its content is taken from the running stock tree. One folder at a time: copied beside the old one, counted,
# swapped in, the old one removed. A run that was cut off is mended by the next run.
# This script never creates, formats, resizes, renames or removes a UBI volume.

ROOT=${SB_STORAGE_ROOT:-}
test -n "$ROOT" || PATH=/sbin:/bin:/usr/sbin:/usr/bin
MODE=$1
VOLUME=$ROOT/sys/class/ubi/ubi0_5
# the volume is known by its name; it has number 5 unless something else had that number when it was made
for v in "$ROOT"/sys/class/ubi/ubi0_*; do
    name=
    test -r "$v/name" && read -r name <"$v/name"
    test "$name" = sbdata && VOLUME=$v
done
NODE=/dev/${VOLUME##*/}
MOUNT=$ROOT/mnt/sbdata
TREE=$MOUNT/applets
STOCK=$ROOT/usr/share/jive/applets
FW=$ROOT/tmp/sb-rebase-fw
FWDEV=${SB_REBASE_FWDEV:-/dev/mtdblock:cramfs}
FWAPPS=$FW/usr/share/jive/applets
MARK=$TREE/.firmware
MOUNTS=$ROOT/proc/mounts
VERSION=$ROOT/etc/squeezeos.version
COUNT=$ROOT/etc/standalonebase/boot-unfinished

say() { echo "REBASE: $*" >&2; }

cleanup() {
    test "${FW_MOUNTED:-0}" = 1 && umount "$FW" 2>/dev/null && rmdir "$FW" 2>/dev/null
    test "${VOL_MOUNTED:-0}" = 1 && umount "$MOUNT" 2>/dev/null
    return 0
}

die() {
    say "STOPPED: $*"
    cleanup
    exit 1
}

mounted_at() {
    awk -v target="$1" '$2 == target { found=1 } END { exit !found }' "$MOUNTS" 2>/dev/null
}

volume_at() {
    awk -v target="$1" -v node="$NODE" '$2 == target && ($1 == "ubi0:sbdata" || $1 == node) { ok=1 } END { exit !ok }' "$MOUNTS" 2>/dev/null
}

files_in() { find "$1" -type f 2>/dev/null | wc -l | tr -d ' '; }

case $MODE in check|backup|apply) ;; *) echo "usage: $0 check|backup|apply" >&2; exit 2 ;; esac

test "$(cat "$VOLUME/name" 2>/dev/null)" = sbdata || die "there is no volume named sbdata"
test "$(cat "$VOLUME/corrupted" 2>/dev/null)" = 0 || die "sbdata is marked corrupted"
test "$(cat "$VOLUME/upd_marker" 2>/dev/null)" = 0 || die "sbdata has its update marker set"
volume_at "$STOCK" && die "the applet folder is the volume's tree now; the rebase runs only on a start from the stock applets"
mounted_at "$STOCK" && die "something else is mounted on the applet folder"
test -d "$STOCK" || die "no stock applet folder"

if mounted_at "$MOUNT"; then
    volume_at "$MOUNT" || die "the mount point holds something that is not sbdata"
else
    mkdir -p "$MOUNT" || die "cannot make the mount point"
    mount -t ubifs ubi0:sbdata "$MOUNT" || die "sbdata did not mount"
    VOL_MOUNTED=1
fi
test -d "$TREE/StandaloneBase" || die "the volume holds no applet tree with StandaloneBase"

if test "$MODE" = backup; then
    say "the applet tree as a tar: $(files_in "$TREE") files"
    tar -cf - -C "$MOUNT" applets
    rc=$?
    cleanup
    exit $rc
fi

mkdir -p "$FW" || die "cannot make the folder for the firmware image"
mounted_at "$FW" && die "the firmware image folder is in use"
mount -t cramfs -o ro "$FWDEV" "$FW" || die "the firmware image did not mount read-only"
FW_MOUNTED=1
test -d "$FWAPPS" || die "the firmware image holds no applet folder"

running=$(sed -n '1p' "$VERSION" 2>/dev/null)
image=$(sed -n '1p' "$FW/etc/squeezeos.version" 2>/dev/null)
made=$(sed -n '1p' "$MARK" 2>/dev/null)
test -n "$running" || die "the running firmware's version cannot be read"
test "$running" = "$image" || die "the firmware image says '$image', the running system '$running'"
say "running firmware '$running'; the tree's mark says '${made:-none}'"

# A run that was cut off: put a folder back whose swap was half made, drop a copy that was not finished.
for old in "$TREE"/*.rebase-old; do
    test -d "$old" || continue
    name=$(basename "$old" .rebase-old)
    if test -d "$TREE/$name"; then
        say "leftover of an earlier run: $name.rebase-old (the new $name is in place)"
        test "$MODE" = apply && rm -rf "$TREE/$name.rebase-old"
    else
        say "leftover of an earlier run: $name was moved away and not replaced; putting it back"
        test "$MODE" = apply && { mv "$old" "$TREE/$name" || die "cannot put $name back"; }
    fi
done
for new in "$TREE"/*.rebase-new; do
    test -d "$new" || continue
    say "leftover of an earlier run: $(basename "$new"), an unfinished copy"
    test "$MODE" = apply && rm -rf "$TREE/$(basename "$new" .rebase-new).rebase-new"
done

replaced=0
added=0
for dir in "$FWAPPS"/*; do
    test -d "$dir" || continue
    name=$(basename "$dir")
    test -d "$STOCK/$name" || { say "in the firmware image but not in the stock tree, left alone: $name"; continue; }
    if test -d "$TREE/$name"; then kind=replace; replaced=$((replaced + 1)); else kind=add; added=$((added + 1)); fi
    test "$MODE" = check && { test "$kind" = add && say "would add $name"; continue; }
    want=$(files_in "$STOCK/$name")
    cp -a "$STOCK/$name" "$TREE/$name.rebase-new" || { rm -rf "$TREE/$name.rebase-new"; die "copy of $name failed"; }
    have=$(files_in "$TREE/$name.rebase-new")
    test "$want" = "$have" || { rm -rf "$TREE/$name.rebase-new"; die "copy of $name has $have files, the stock folder $want"; }
    if test "$kind" = replace; then
        mv "$TREE/$name" "$TREE/$name.rebase-old" || { rm -rf "$TREE/$name.rebase-new"; die "cannot move the old $name aside"; }
    fi
    mv "$TREE/$name.rebase-new" "$TREE/$name" || die "cannot move the new $name into place"
    test "$kind" = replace && rm -rf "$TREE/$name.rebase-old"
done

kept=0
for dir in "$TREE"/*; do
    test -d "$dir" || continue
    name=$(basename "$dir")
    test -d "$FWAPPS/$name" && continue
    kept=$((kept + 1))
    test "$MODE" = check && say "would keep (not the firmware's): $name"
done

if test "$MODE" = check; then
    say "CHECK ONLY: $replaced firmware folders would be replaced, $added added, $kept kept; nothing was written"
    cleanup
    exit 0
fi

echo "$running" >"$MARK.new" && mv "$MARK.new" "$MARK" || die "the firmware mark could not be written"
rm -f "$COUNT" 2>/dev/null
sync
say "DONE: $replaced firmware folders replaced, $added added, $kept kept; the mark now says '$(sed -n '1p' "$MARK")'; reboot to start from the volume"
cleanup
exit 0
