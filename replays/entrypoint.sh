#!/bin/sh
# Receives the other servers' replays, and sends them this one's every minute.
set -eu
: "${PEERS:?set it to the addresses of the other servers, with spaces between}"

password=$(cat /run/secrets/replays-password)
: "${password:?the replays-password file is empty}"
(umask 077 && printf 'replays:%s\n' "$password" > /tmp/rsyncd.secrets)

# Clear what rsync was still receiving when the container last stopped.
find /replays -name '.*.replay.??????' -delete || true

# Each server gets its own loop, so a slow one doesn't hold up the others.
for peer in $PEERS; do
    while :; do
        PEER=$peer RSYNC_PASSWORD=$password /sync.sh ||
            echo "sync to $peer failed, trying again in a minute" >&2
        sleep 60
    done &
done

exec rsync --daemon --no-detach --config=/rsyncd.conf --log-file=/dev/stdout
