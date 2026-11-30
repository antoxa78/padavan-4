#!/bin/sh
# Temporarily disable DNS filtering without stopping the resolver.
BIN=$(cd "$(dirname "$0")" && pwd)
WORK=/tmp/adblock
PID=/var/run/adblock-dnsmasq.pid

# Serialize with update.sh and stop.sh so a completed pause cannot be
# overwritten by an update that started earlier.
exec 8>"/tmp/adblock-state.lock"
flock -x 8 || exit 1

MIN=$(nvram get adblock_pause_minutes)
case "$MIN" in ''|*[!0-9]*) MIN=60;; esac
[ "$MIN" -lt 1 ] && MIN=1
[ "$MIN" -gt 1440 ] && MIN=1440

NOW=$(date +%s)
UNTIL=$((NOW + MIN * 60))

# Set the pause state before touching the live files.  start.sh and the
# watchdog use pause_until to decide whether to repopulate the lists;
# setting it first closes the race where wildcard rules could be restored
# while the resolver is restarting.
nvram set adblock_pause_until="$UNTIL"
nvram set adblock_phase=paused
nvram set adblock_progress=""
nvram set adblock_status="pausing (DNS filtering off)"
nvram commit

mkdir -p "$WORK"
: > "$WORK/hosts.v4"
: > "$WORK/hosts.v6"
: > "$WORK/wildcard.conf"
chmod 644 "$WORK/hosts.v4" "$WORK/hosts.v6" "$WORK/wildcard.conf"

# Wildcard rules are read from conf-file only at startup, so a reload is
# not enough: restart the resolver with the live wildcard file empty.
if [ "$(nvram get sw_mode)" = "3" ]; then
    "$BIN/restart.sh" >/dev/null 2>&1 || \
        logger -t adblock "pause restart failed"
else
    if [ -x /tmp/restart_dhcpd ]; then
        /tmp/restart_dhcpd >/dev/null 2>&1
    else
        killall dnsmasq 2>/dev/null
        sleep 1
        /usr/sbin/dnsmasq
    fi
fi

nvram set adblock_status="paused (DNS filtering off)"
nvram commit
logger -t adblock "paused for $MIN minutes (until epoch $UNTIL)"
echo "paused until $UNTIL"
