#!/bin/sh
# Keep the AP-mode Adblock resolver pointed at the real upstream DNS server.
# Router mode uses the firmware's own dnsmasq, so this file is only consumed
# when sw_mode=3 (Access Point).
DIR=/etc/storage/adblock
PID=/var/run/adblock-dnsmasq.pid
RESOLV=${ADBLOCK_SYSTEM_RESOLV:-/etc/resolv.conf}

valid_ipv4() {
    printf '%s\n' "$1" | awk -F. '
        NF != 4 { exit 1 }
        {
            for (i = 1; i <= 4; i++) {
                if ($i !~ /^[0-9][0-9]*$/ || $i + 0 > 255)
                    exit 1
            }
            exit 0
        }'
}

usable_ipv4() {
    valid_ipv4 "$1" || return 1
    case "$1" in
        0.0.0.0|127.*|169.254.*|255.255.255.255) return 1 ;;
    esac
    [ "$1" = "$LANIP" ] && return 1
    return 0
}

detect_upstream() {
    # 1. The firmware-generated system resolver file.  In AP mode it contains
    #    the configured LAN DNS servers, the DHCP-provided DNS, or the gateway.
    if [ -r "$RESOLV" ]; then
        while read -r key addr ignored; do
            [ "$key" = "nameserver" ] || continue
            if usable_ipv4 "$addr"; then
                printf '%s\n' "$addr"
                return 0
            fi
        done < "$RESOLV"
    fi

    # 2. The live default route (DHCP or a configured AP gateway).
    GW=$(ip route 2>/dev/null | awk '/^default / {
        for (i = 2; i <= NF; i++)
            if ($i == "via") { print $(i + 1); exit }
    }')
    if usable_ipv4 "$GW"; then
        printf '%s\n' "$GW"
        return 0
    fi

    # 3. The AP gateway still stored in NVRAM while the link is coming up.
    GW=$(nvram get lan_gateway)
    if usable_ipv4 "$GW"; then
        printf '%s\n' "$GW"
        return 0
    fi

    # 4. Explicit LAN DNS entries.
    for key in lan_dns1 lan_dns2; do
        DNS=$(nvram get "$key")
        if usable_ipv4 "$DNS"; then
            printf '%s\n' "$DNS"
            return 0
        fi
    done

    return 1
}

current_upstream() {
    awk '$1 == "nameserver" { print $2; exit }' "$DIR/resolv.conf" 2>/dev/null
}

write_upstream() {
    TMP="$DIR/resolv.conf.$$"
    if [ -n "$1" ]; then
        printf 'nameserver %s\n' "$1" > "$TMP" || { rm -f "$TMP"; return 1; }
    else
        : > "$TMP" || { rm -f "$TMP"; return 1; }
    fi
    chmod 644 "$TMP" 2>/dev/null
    mv -f "$TMP" "$DIR/resolv.conf"
}

reload_resolver() {
    [ -s "$PID" ] || return 0
    RPID=$(cat "$PID" 2>/dev/null)
    [ -n "$RPID" ] || return 0
    kill -0 "$RPID" 2>/dev/null || return 0
    kill -HUP "$RPID" 2>/dev/null
}

LANIP=$(ip -4 addr show br0 2>/dev/null |
    awk '/inet / { sub(/\/.*/, "", $2); print $2; exit }')
[ -z "$LANIP" ] && LANIP=$(nvram get lan_ipaddr)

case "$1" in
    --write)
        UP=$(detect_upstream)
        if [ -n "$UP" ]; then
            OLD=$(current_upstream)
            write_upstream "$UP" || exit 1
            # start.sh may keep an already healthy resolver running, so make
            # it read the new upstream file without a full restart.
            [ "$UP" != "$OLD" ] && reload_resolver
            printf '%s\n' "$UP"
        else
            OLD=$(current_upstream)
            if [ -n "$OLD" ]; then
                # The uplink may simply not be up yet.  Keep the last known
                # server instead of breaking DNS on an unrelated restart.
                logger -t adblock "upstream DNS not detected; keeping $OLD"
                printf '%s\n' "$OLD"
            else
                write_upstream "" || exit 1
                logger -t adblock "upstream DNS not detected; set the AP gateway or LAN DNS"
            fi
        fi
        ;;
    --sync)
        UP=$(detect_upstream)
        [ -z "$UP" ] && exit 0
        OLD=$(current_upstream)
        [ "$UP" = "$OLD" ] && exit 0
        write_upstream "$UP" || exit 1
        reload_resolver
        logger -t adblock "upstream DNS changed: ${OLD:-none} -> $UP"
        ;;
    --get)
        detect_upstream
        ;;
    *)
        echo "usage: $0 --write|--sync|--get" >&2
        exit 2
        ;;
esac
