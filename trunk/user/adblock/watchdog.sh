#!/bin/sh
BIN=$(cd "$(dirname "$0")" && pwd)
DIR=/etc/storage/adblock
WORK=/tmp/adblock
PID=/var/run/adblock-dnsmasq.pid

ipv6_enabled() {
	case "$(nvram get ip6_service)" in
		static|dhcp6|6in4|6to4|6rd) return 0 ;;
		*) return 1 ;;
	esac
}

# Flush the query log into the daily statistics table once a minute.
if [ "$(nvram get adblock_enable)" != "0" ]; then
    "$BIN/stats_collect.sh" >/dev/null 2>&1
fi

for L in update.lock start.lock; do
    if [ -f "$WORK/$L" ] && kill -0 "$(cat "$WORK/$L")" 2>/dev/null; then
        exit 0
    fi
done

LOG=/tmp/adblock-queries.log
if [ -f "$LOG" ] && [ "$(wc -c < "$LOG")" -gt 2000000 ]; then
    : > "$LOG"
fi

if [ "$(nvram get adblock_enable)" = "0" ]; then
    exit 0
fi

# Wi-Fi restarts can flush the bridge filter table.  Re-assert the optional
# IPv6 DNS guard without disturbing a healthy resolver.
if [ "$(nvram get sw_mode)" = "3" ] && [ -x "$BIN/dns6.sh" ]; then
    "$BIN/dns6.sh" sync >/dev/null 2>&1
fi

# The AP uplink can come up after Adblock starts.  Follow the live gateway
# without restarting the resolver when the upstream changes.
if [ "$(nvram get sw_mode)" = "3" ] && [ -x "$BIN/upstream.sh" ]; then
    "$BIN/upstream.sh" --sync >/dev/null 2>&1
fi

# Pause handling must run before the list-repair checks below, because a
# paused resolver intentionally has empty hosts files.
PAUSE_UNTIL=$(nvram get adblock_pause_until)
case "$PAUSE_UNTIL" in ''|*[!0-9]*) PAUSE_UNTIL=0;; esac
NOW=$(date +%s)
if [ "$PAUSE_UNTIL" -gt "$NOW" ] 2>/dev/null; then
    exit 0
fi
if [ "$PAUSE_UNTIL" -gt 0 ] 2>/dev/null; then
    "$BIN/resume.sh" >/dev/null 2>&1
    exit 0
fi

if [ "$(nvram get sw_mode)" = "3" ]; then
    if [ -s "$PID" ] && kill -0 "$(cat "$PID")" 2>/dev/null; then
        if [ -s "$WORK/hosts.v4" ] && { ! ipv6_enabled || [ -s "$WORK/hosts.v6" ]; }; then
            exit 0
        fi
        # Resolver is alive but a list vanished: rebuild at most every 5 min.
        STAMP=$WORK/last_rebuild
        NOW=$(date +%s)
        if [ -f "$STAMP" ] && [ $((NOW - $(cat "$STAMP"))) -lt 300 ]; then
            exit 0
        fi
        echo "$NOW" > "$STAMP"
        "$BIN/start.sh" >/dev/null 2>&1
        exit 0
    fi
    "$BIN/start.sh" >/dev/null 2>&1
else
    # Router mode: the rc watchdog owns dnsmasq; only repair our lists/include.
    if [ -s "$WORK/hosts.v4" ] && { ! ipv6_enabled || [ -s "$WORK/hosts.v6" ]; } && [ -f "$DIR/dnsmasq.d/adblock.conf" ]; then
        exit 0
    fi
    STAMP=$WORK/last_rebuild
    NOW=$(date +%s)
    if [ -f "$STAMP" ] && [ $((NOW - $(cat "$STAMP"))) -lt 300 ]; then
        exit 0
    fi
    echo "$NOW" > "$STAMP"
    "$BIN/start.sh" >/dev/null 2>&1
fi
