#!/bin/sh
# Receives the other server's replays, and sends it this one's every minute.
set -eu
: "${PEER:?set it to the address of the other server}"

password=$(cat /run/secrets/replays-password)
: "${password:?the replays-password file is empty}"
(umask 077 && printf 'replays:%s\n' "$password" > /tmp/rsyncd.secrets)

while :; do
    RSYNC_PASSWORD=$password /sync.sh || echo "sync failed, trying again in a minute" >&2
    sleep 60
done &

exec rsync --daemon --no-detach --config=/rsyncd.conf --log-file=/dev/stdout
