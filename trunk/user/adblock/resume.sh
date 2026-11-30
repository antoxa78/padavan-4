#!/bin/sh
# Restore DNS filtering after a pause.  The live lists are decompressed from
# the persisted gzip so no network download is needed.
BIN=$(cd "$(dirname "$0")" && pwd)
DIR=/etc/storage/adblock
WORK=/tmp/adblock
PID=/var/run/adblock-dnsmasq.pid

# Serialize with update.sh and pause.sh.
exec 8>"/tmp/adblock-state.lock"
flock -x 8 || exit 1

ipv6_enabled() {
	case "$(nvram get ip6_service)" in
		static|dhcp6|6in4|6to4|6rd) return 0 ;;
		*) return 1 ;;
	esac
}

# Clear the pause flag before restoring/restarting.  start.sh/watchdog
# will then copy the persistent wildcard instead of emptying the live one.
nvram set adblock_pause_until=0
nvram set adblock_phase=resuming
nvram set adblock_progress=""
nvram set adblock_status="resuming DNS filtering..."
nvram commit

mkdir -p "$WORK"

RESTORED=0
if [ -s "$DIR/hosts.gz" ]; then
    if gzip -dc "$DIR/hosts.gz" > "$WORK/hosts.v4.tmp" 2>/dev/null && [ -s "$WORK/hosts.v4.tmp" ]; then
        mv "$WORK/hosts.v4.tmp" "$WORK/hosts.v4"
        if ipv6_enabled; then
            sed 's/^0\.0\.0\.0 /::1 /' "$WORK/hosts.v4" > "$WORK/hosts.v6.tmp" 2>/dev/null &&
                mv "$WORK/hosts.v6.tmp" "$WORK/hosts.v6"
        else
            : > "$WORK/hosts.v6"
        fi
        RESTORED=1
    else
        rm -f "$WORK/hosts.v4.tmp"
    fi
fi

if [ "$RESTORED" = "1" ]; then
    cp -f "$DIR/wildcard.conf" "$WORK/wildcard.conf" 2>/dev/null || \
        : > "$WORK/wildcard.conf"
    chmod 644 "$WORK/hosts.v4" "$WORK/hosts.v6" "$WORK/wildcard.conf"
    if [ "$(nvram get sw_mode)" = "3" ]; then
        # Restart so both the hosts lists and the live wildcard conf-file
        # are reloaded.
        if ! "$BIN/restart.sh" >/dev/null 2>&1; then
            nvram set adblock_phase=error
            nvram set adblock_status="resume failed: DNS restart"
            nvram commit
            exit 1
        fi
    else
        if [ -x /tmp/restart_dhcpd ]; then
            /tmp/restart_dhcpd >/dev/null 2>&1
        else
            killall dnsmasq 2>/dev/null
            sleep 1
            /usr/sbin/dnsmasq
        fi
    fi
    LINES=$(grep -c '^0\.0\.0\.0 ' "$WORK/hosts.v4")
    nvram set adblock_phase=idle
    nvram set adblock_progress=""
    nvram set adblock_status="$LINES domains (resumed)"
    nvram commit
    logger -t adblock "resumed with $LINES domains"
else
    # No persisted list: let start.sh rebuild normally.  The pause flag is
    # already cleared above.
    "$BIN/start.sh" >/dev/null 2>&1
fi
