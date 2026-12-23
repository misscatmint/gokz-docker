#!/bin/sh
# Sends the replays that are new since the last sync to $PEER.
set -eu
cd /replays

list=$(mktemp)
trap 'rm -f "$list"' EXIT

# Without this file, everything is sent. The 3 minutes cover files that the last
# sync skipped for being too new.
synced=.synced-$PEER
touch -d '3 minutes ago' "$synced.new"
newer=
[ ! -e "$synced" ] || newer="-cnewer $synced"

failed=
# send <rsync option> <folder>...
send() {
    option=$1
    shift
    # Files under a minute old may still be written to.
    # shellcheck disable=SC2086
    find "$@" -name '*.replay' -mmin +1 $newer -print0 > "$list" || failed=1
    [ -s "$list" ] || return 0
    rsync -t --from0 --files-from="$list" "$option" --contimeout=10 \
          --timeout=60 --bwlimit=10m --out-format="sent %n to $PEER" \
          . "rsync://replays@$PEER:8730/replays/" || failed=1
}

# A run's file never changes. A jump's is replaced by the player's next best.
send --ignore-existing _runs _cheaters _imported
send --update _jumps

# A file that can't be sent holds back the stamp, but not the other files.
[ -z "$failed" ] && mv "$synced.new" "$synced"
