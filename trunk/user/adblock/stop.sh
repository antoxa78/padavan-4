#!/bin/sh
BIN=$(cd "$(dirname "$0")" && pwd)
DIR=/etc/storage/adblock
PID=/var/run/adblock-dnsmasq.pid
CRON=/etc/storage/cron/crontabs/admin

# Let an in-flight update finish its critical section, then make "disabled"
# the final state.
exec 8>"/tmp/adblock-state.lock"
flock -x 8 || exit 1

# Remove only Adblock-owned entries, under the same lock used by start.sh and
# the reboot scheduler.  The command-column match migrates untagged entries
# left by older firmware without deleting unrelated user commands.
if [ -f "$CRON" ]; then
    (
        flock -x 9
        TMP="/tmp/adblock-cron.$$"
        awk '
            /^# adblock-managed-begin$/ { skip = 1; next }
            /^# adblock-managed-end$/ { skip = 0; next }
            skip { next }
            $6 ~ /^\/usr\/sbin\/adblock\/(watchdog|update)\.sh$/ { next }
            { print }
        ' "$CRON" > "$TMP" && chmod 600 "$TMP" && mv "$TMP" "$CRON"
        rm -f "$TMP"
    ) 9>"/tmp/adblock-cron.lock"
    touch /etc/storage/cron/crontabs
fi

if [ "$(nvram get sw_mode)" = "3" ]; then
    iptables -t nat -D PREROUTING -i br0 -p udp --dport 53 -j REDIRECT --to-ports 53 2>/dev/null
    iptables -t nat -D PREROUTING -i br0 -p tcp --dport 53 -j REDIRECT --to-ports 53 2>/dev/null
    ip6tables -D FORWARD -i br0 -p udp --dport 53 -j DROP 2>/dev/null
    ip6tables -D FORWARD -i br0 -p tcp --dport 53 -j DROP 2>/dev/null
    [ -s "$PID" ] && kill "$(cat "$PID")" 2>/dev/null
    rm -f "$PID"
else
    rm -f "$DIR/dnsmasq.d/adblock.conf"
    sed -i '\|conf-dir=/etc/storage/adblock/dnsmasq.d|d' /etc/storage/dnsmasq/dnsmasq.conf 2>/dev/null
    if [ -x /tmp/restart_dhcpd ]; then
        /tmp/restart_dhcpd
    else
        killall dnsmasq 2>/dev/null
        sleep 1
        /usr/sbin/dnsmasq
    fi
fi
[ -x "$BIN/dns6.sh" ] && "$BIN/dns6.sh" remove >/dev/null 2>&1
nvram set adblock_status="disabled"
nvram set adblock_phase=disabled
nvram set adblock_progress=""
nvram commit
logger -t adblock "stopped"
