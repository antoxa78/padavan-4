#!/bin/sh
BIN=$(cd "$(dirname "$0")" && pwd)
DIR=/etc/storage/adblock
WORK=/tmp/adblock
SOURCES=$DIR/sources.conf
PID=/var/run/adblock-dnsmasq.pid
LOCK=$WORK/update.lock
MUTATION_LOCK=/tmp/adblock-mutation.lock
STATE_LOCK=/tmp/adblock-state.lock
LOG=/tmp/adblock-update.log
QLOG=/tmp/adblock-queries.log
CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt

ipv6_enabled() {
	case "$(nvram get ip6_service)" in
		static|dhcp6|6in4|6to4|6rd) return 0 ;;
		*) return 1 ;;
	esac
}

mkdir -p "$WORK"
exec >> "$LOG" 2>&1

if [ -f "$LOCK" ] && kill -0 "$(cat "$LOCK")" 2>/dev/null; then
    echo "=== $(date '+%Y-%m-%d %H:%M:%S') update skipped: already running ==="
    logger -t adblock "update already running"
    exit 1
fi

: > "$LOG"
T0=$(date +%s)
START_TS=$(date '+%Y-%m-%d %H:%M')
echo "=== $START_TS update start ==="
echo $$ > "$LOCK"
trap 'rm -f "$LOCK"' EXIT

# Only one mutation operation (update or allow) may run at a time.  The PID
# files above remain for UI/status compatibility; this lock closes their
# check-then-write race.
exec 7>"$MUTATION_LOCK"
if ! flock -n 7; then
    echo "=== update skipped: another mutation is running ==="
    logger -t adblock "update skipped: another mutation is running"
    exit 1
fi

# Our update lock is held; abort if an allow action is applying its change.
if [ -f "$WORK/allow.lock" ] && kill -0 "$(cat "$WORK/allow.lock")" 2>/dev/null; then
    echo "=== update skipped: allow in progress ==="
    logger -t adblock "update skipped: allow in progress"
    exit 1
fi

if [ "$(nvram get adblock_enable)" = "0" ]; then
    echo "=== update skipped: adblock is disabled ==="
    logger -t adblock "update skipped: disabled"
    "$BIN/stop.sh" >/dev/null 2>&1
    exit 0
fi

# A paused adblock must not be rebuilt by a scheduled update.
PAUSE_UNTIL=$(nvram get adblock_pause_until)
case "$PAUSE_UNTIL" in ''|*[!0-9]*) PAUSE_UNTIL=0;; esac
if [ "$PAUSE_UNTIL" -gt "$(date +%s)" ] 2>/dev/null; then
    echo "=== update skipped: adblock is paused ==="
    logger -t adblock "update skipped: paused"
    nvram set adblock_phase=paused
    nvram set adblock_progress=""
    nvram set adblock_status="paused (DNS filtering off)"
    nvram commit
    exit 0
fi

nvram set adblock_phase=downloading
nvram set adblock_progress="starting"
nvram set adblock_update_started="$START_TS"
nvram set adblock_last_attempt="$START_TS starting"
nvram set adblock_status="updating..."

SRC_STATUS=""

# Convert an HTTP Last-Modified value (RFC 1123, GMT) to local time.
http_date_to_local() {
    [ -n "$1" ] || return 1
    _lm_utc=$(date -D '%a, %d %b %Y %H:%M:%S GMT' -d "$1" '+%Y-%m-%d %H:%M' 2>/dev/null) ||
        _lm_utc=$(date -D '%a, %d %b %Y %H:%M:%S UTC' -d "$1" '+%Y-%m-%d %H:%M' 2>/dev/null) ||
        return 1
    _lm_epoch=$(date -u -D '%Y-%m-%d %H:%M' -d "$_lm_utc" '+%s' 2>/dev/null) || return 1
    date -d "@$_lm_epoch" '+%Y-%m-%d %H:%M' 2>/dev/null
}

# GitHub raw does not send Last-Modified; ask the commits API for the file.
github_api_url() {
    _gh=${1#https://raw.githubusercontent.com/}
    [ "$_gh" != "$1" ] || return 1
    _owner=${_gh%%/*}; _gh=${_gh#*/}
    _repo=${_gh%%/*}; _gh=${_gh#*/}
    _branch=${_gh%%/*}; _path=${_gh#*/}
    [ -n "$_owner" ] && [ -n "$_repo" ] && [ -n "$_branch" ] && [ -n "$_path" ] || return 1
    _path=$(printf '%s' "$_path" | sed 's/+/%2B/g; s/ /%20/g')
    printf 'https://api.github.com/repos/%s/%s/commits?path=%s&sha=%s&per_page=1' \
        "$_owner" "$_repo" "$_path" "$_branch"
}

utc_iso_to_local() {
    [ -n "$1" ] || return 1
    _iso=$(printf '%s' "$1" | sed 's/\.[0-9]*Z$/Z/')
    _iso=$(date -D '%Y-%m-%dT%H:%M:%SZ' -d "$_iso" '+%Y-%m-%d %H:%M' 2>/dev/null) || return 1
    _iso_epoch=$(date -u -D '%Y-%m-%d %H:%M' -d "$_iso" '+%s' 2>/dev/null) || return 1
    date -d "@$_iso_epoch" '+%Y-%m-%d %H:%M' 2>/dev/null
}

# HTTPS downloads fail with certificate errors until NTP sets the clock.
wait_for_clock() {
    _clock_wait=0
    while [ "$(date +%Y)" -lt 2024 ]; do
        [ "$_clock_wait" -ge 120 ] && return 1
        nvram set adblock_progress="waiting for system clock"
        sleep 2
        _clock_wait=$((_clock_wait + 2))
    done
    return 0
}

fail_update() {
    REASON="$1"
    logger -t adblock "$REASON"
    echo "FAILED: $REASON"
    nvram set adblock_source_status="$SRC_STATUS"
    nvram set adblock_phase=error
    nvram set adblock_progress="$REASON"
    nvram set adblock_status="$REASON"
    nvram set adblock_last_attempt="$(date '+%Y-%m-%d %H:%M') failed: $REASON"
    nvram set adblock_config_dirty=1
    nvram commit
    rm -f "$LOCK"
    # Keep the previous list alive and preserve the error status.
    ADBLOCK_KEEP_STATUS=1 ADBLOCK_NO_UPDATE=1 "$BIN/start.sh" >/dev/null 2>&1
    exit 1
}

[ -f "$SOURCES" ] || : > "$SOURCES"
[ -s "$DIR/custom.allow" ] || echo '# no allowlist' > "$DIR/custom.allow"

if ! wait_for_clock; then
    fail_update "update failed: system clock is not set"
fi
if [ ! -s "$CA_BUNDLE" ]; then
    fail_update "update failed: CA certificate bundle is missing"
fi
if ! command -v curl >/dev/null 2>&1; then
    fail_update "update failed: curl is not installed"
fi
nvram set adblock_progress="starting"

# Snapshot the configuration for this run.  Settings saved while the update is
# running must not produce a half-old/half-new blocklist.
cp "$SOURCES" "$WORK/config.sources" 2>/dev/null || : > "$WORK/config.sources"
cp "$DIR/custom.hosts" "$WORK/config.custom" 2>/dev/null || : > "$WORK/config.custom"
cp "$DIR/custom.allow" "$WORK/config.allow" 2>/dev/null || : > "$WORK/config.allow"
cp "$DIR/wildcard.conf" "$WORK/config.wildcard" 2>/dev/null || : > "$WORK/config.wildcard"
cp "$DIR/options.conf" "$WORK/config.options" 2>/dev/null || : > "$WORK/config.options"
cp "$DIR/doh.conf" "$WORK/config.doh" 2>/dev/null || : > "$WORK/config.doh"
CONFIG_HASH=$( { cat "$WORK/config.sources"; echo '---'; cat "$WORK/config.custom"; echo '---'; cat "$WORK/config.allow"; echo '---'; cat "$WORK/config.wildcard"; echo '---'; cat "$WORK/config.options"; echo '---'; cat "$WORK/config.doh"; } | md5sum | cut -d' ' -f1)
# Resolver options (wildcard/DoH/rebind) are only read at startup, unlike the
# addn-hosts lists which can be reloaded with SIGHUP.
OPTIONS_HASH=$( { cat "$WORK/config.wildcard"; echo '---'; cat "$WORK/config.options"; echo '---'; cat "$WORK/config.doh"; } | md5sum | cut -d' ' -f1)

rm -f "$WORK"/src.* "$WORK"/hosts.v4.raw "$WORK"/hosts.v4.new "$WORK"/hosts.v6.new \
      "$WORK"/hosts.gz.new "$WORK"/hosts.gz.bak "$WORK"/hosts

TOTAL=0
while IFS= read -r url; do
    case "$url" in ''|'#'*) continue;; esac
    TOTAL=$((TOTAL + 1))
done < "$WORK/config.sources"

AVAIL=$(df -k /tmp 2>/dev/null | awk 'NR==2 {print $4}')
# Rebuilds keep the live lists in /tmp for rollback, so the free-space floor
# must fit downloads + one raw/new list pair rather than a full empty build.
if [ -n "$AVAIL" ] && [ "$AVAIL" -lt 12288 ]; then
    fail_update "update failed: not enough free space in /tmp"
fi

N=0
OK=0
while IFS= read -r url; do
    case "$url" in ''|'#'*) continue;; esac
    N=$((N + 1))
    SRC_TS=$(date '+%m-%d %H:%M')
    nvram set adblock_progress="$N/$TOTAL sources"
    SRC_TIME=""
    # Cap each download at 50 MiB so one bad source cannot fill /tmp.
    # Use curl with an explicit CA bundle and reject non-HTTPS redirects;
    # BusyBox wget 1.24 does not authenticate HTTPS servers.
    if (
            ulimit -f 102400 2>/dev/null
            curl --fail --silent --show-error --location --max-redirs 5 \
                --proto '=https' --proto-redir '=https' --tlsv1.2 \
                --cacert "$CA_BUNDLE" --max-time 60 \
                --output "$WORK/src.$N" "$url"
        ); then
        if [ -z "$SRC_TIME" ]; then
            case "$url" in
                https://raw.githubusercontent.com/*)
                    API=$(github_api_url "$url" 2>/dev/null)
                    if [ -n "$API" ] && curl --fail --silent --show-error \
                            --location --max-redirs 3 --proto '=https' \
                            --proto-redir '=https' --tlsv1.2 \
                            --cacert "$CA_BUNDLE" --max-time 10 \
                            --user-agent "adblock-router" \
                            --output "$WORK/github.json" "$API" 2>/dev/null; then
                        GH_DATE=$(sed -n 's/.*"date"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' \
                            "$WORK/github.json" | head -1)
                        SRC_TIME=$(utc_iso_to_local "$GH_DATE" 2>/dev/null)
                    fi
                    rm -f "$WORK/github.json"
                    ;;
            esac
        fi
        SIZE=$(wc -c < "$WORK/src.$N")
        # Count domains this file can actually contribute, not raw lines.
        # A website URL downloads HTML with plenty of lines but no hosts data.
        SRC_LINES=$(tr -d '\r' < "$WORK/src.$N" 2>/dev/null |
            grep -cE '^(0\.0\.0\.0|127\.0\.0\.1|::1|::|255\.255\.255\.255)[[:space:]]+[a-zA-Z0-9_.-]+|^[a-zA-Z0-9_.-]+\.[a-zA-Z0-9_.-]+$')
        if [ "$SIZE" -gt 52428800 ]; then
            logger -t adblock "source too large: $url"
            SRC_STATUS="$SRC_STATUS$url|0|failed|$SRC_TS|
"
            rm -f "$WORK/src.$N"
        elif [ "$SIZE" -gt 0 ] && [ "$SRC_LINES" -gt 0 ]; then
            OK=$((OK + 1))
            SRC_STATUS="$SRC_STATUS$url|$SRC_LINES|ok|$SRC_TS|$SRC_TIME
"
        else
            logger -t adblock "no usable domains: $url"
            SRC_STATUS="$SRC_STATUS$url|0|empty|$SRC_TS|$SRC_TIME
"
            rm -f "$WORK/src.$N"
        fi
    else
        logger -t adblock "download failed: $url"
        SRC_STATUS="$SRC_STATUS$url|0|failed|$SRC_TS|
"
        rm -f "$WORK/src.$N"
    fi
done < "$WORK/config.sources"

echo "sources: $OK/$TOTAL downloaded ($(($(date +%s) - T0))s)"
nvram set adblock_progress="$OK/$TOTAL sources downloaded"

HAS_CUSTOM=0
if grep -qEv '^[[:space:]]*(#|$)' "$WORK/config.custom" 2>/dev/null; then
    HAS_CUSTOM=1
fi
if [ "$OK" -eq 0 ] && [ "$HAS_CUSTOM" = "0" ]; then
    fail_update "update failed: no sources and no custom domains"
fi

# Keep the previous gzip in /tmp as a rollback copy.
[ -f "$DIR/hosts.gz" ] && cp "$DIR/hosts.gz" "$WORK/hosts.gz.bak"

nvram set adblock_phase=merging
nvram set adblock_progress="$OK/$TOTAL sources"

# Build the allowlist regex once (exact domains and their subdomains).
ALLOW_RE=$(grep -v '^[[:space:]]*#' "$WORK/config.allow" 2>/dev/null |
    tr -d '\r' | tr 'A-Z' 'a-z' |
    grep -E '^[a-z0-9_.-]+$' |
    sed 's/\./\\./g' | tr '\n' '|' | sed 's/|$//')

# Hosts-format lines, single-column domain lines, and custom domains are
# normalized in one pass.  This is deliberately not awk: busybox awk on this
# CPU is ~40x slower and its old suffix check dropped valid domains.
{
    cat "$WORK"/src.* 2>/dev/null |
        grep -E '^(0\.0\.0\.0|127\.0\.0\.1|::1|::|255\.255\.255\.255)[[:space:]]' |
        sed -E 's/^[^[:space:]]+[[:space:]]+//; s/#.*//'
    cat "$WORK"/src.* 2>/dev/null |
        grep -E '^[a-zA-Z0-9_.-]+$'
    [ -f "$WORK/config.custom" ] && sed -E 's/#.*//' "$WORK/config.custom"
} | tr -d '\r' | tr 'A-Z' 'a-z' | tr ' ' '\n' | tr '\t' '\n' |
    sed 's/\.$//' |
    grep -E '^[a-z0-9_.-]+\.[a-z0-9-]*[a-z][a-z0-9-]*$' |
    grep -Ev '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' |
    grep -Ev '^localhost\.localdomain$' |
    { if [ -n "$ALLOW_RE" ]; then grep -Ev "(^|\\.)($ALLOW_RE)$"; else cat; fi; } |
    sed 's/^/0.0.0.0 /' > "$WORK/hosts.v4.raw"

RAW_LINES=$(wc -l < "$WORK/hosts.v4.raw")
# The raw sources are no longer needed and take several MB in the small /tmp.
rm -f "$WORK"/src.*
if [ "$RAW_LINES" -le 250000 ]; then
    if sort -u "$WORK/hosts.v4.raw" > "$WORK/hosts.v4.new" 2>/dev/null; then
        rm -f "$WORK/hosts.v4.raw"
    else
        mv "$WORK/hosts.v4.raw" "$WORK/hosts.v4.new"
    fi
else
    # Avoid sort's in-memory buffer on very large lists.  Duplicate hosts
    # entries are harmless; dnsmasq deduplicates them while loading.
    mv "$WORK/hosts.v4.raw" "$WORK/hosts.v4.new"
fi

LINES=$(wc -l < "$WORK/hosts.v4.new")
echo "domains: $LINES ($(($(date +%s) - T0))s)"
nvram set adblock_progress="$LINES domains"

MIN_LINES=1000
[ "$(nvram get adblock_presets)" = "0" ] && MIN_LINES=1
if [ "$LINES" -lt "$MIN_LINES" ]; then
    fail_update "update rejected: only $LINES domains"
fi
if [ "$LINES" -gt 500000 ]; then
    fail_update "update rejected: $LINES domains is too many"
fi

for d in example.com google.com github.com raw.githubusercontent.com apple.com microsoft.com whatsapp.com paypal.com; do
    if grep -qx "0.0.0.0 $d" "$WORK/hosts.v4.new"; then
        fail_update "update rejected: critical domain $d blocked"
    fi
done
chmod 644 "$WORK/hosts.v4.new"

# Build the matching IPv6 blocklist only when IPv6 is enabled.  On this
# 128MB router the 165k-entry v6 list doubles dnsmasq memory and can wedge
# reloads; IPv6 can be enabled later and v6 will be generated from v4.
if ipv6_enabled; then
    sed 's/^0\.0\.0\.0 /::1 /' "$WORK/hosts.v4.new" > "$WORK/hosts.v6.new" ||
        fail_update "update failed: IPv6 list error"
else
    : > "$WORK/hosts.v6.new"
fi
chmod 644 "$WORK/hosts.v6.new"

# Keep a compressed copy of the IPv4 list in NAND.
gzip -6 -c "$WORK/hosts.v4.new" > "$WORK/hosts.gz.new" ||
    fail_update "update failed: gzip error"
gzip -t "$WORK/hosts.gz.new" ||
    fail_update "update failed: gzip test error"

GZ_SIZE=$(wc -c < "$WORK/hosts.gz.new")
if [ "$GZ_SIZE" -gt 4000000 ]; then
    fail_update "update rejected: gzip is too large"
fi

# Serialize the final state transition with pause.sh and stop.sh.  Whichever
# action gets the lock last is the state the user sees.
exec 8>"$STATE_LOCK"
flock -x 8 || fail_update "update failed: state lock error"

if [ "$(nvram get adblock_enable)" = "0" ]; then
    echo "=== update stopped: adblock was disabled during apply ==="
    rm -f "$WORK/hosts.v4.new" "$WORK/hosts.v6.new" "$WORK/hosts.gz.new"
    nvram set adblock_phase=disabled
    nvram set adblock_progress=""
    nvram set adblock_status="disabled"
    nvram commit
    exit 0
fi

# If the user paused while this update was running, discard the new lists.
# Pause and update share STATE_LOCK, so no pause can slip between this check
# and the DNS reload below.
PAUSE_NOW=$(nvram get adblock_pause_until)
case "$PAUSE_NOW" in ''|*[!0-9]*) PAUSE_NOW=0;; esac
if [ "$PAUSE_NOW" -gt "$(date +%s)" ] 2>/dev/null; then
    echo "=== update paused during apply; discarding new list ==="
    rm -f "$WORK/hosts.v4.new" "$WORK/hosts.v6.new" "$WORK/hosts.gz.new"
    : > "$WORK/hosts.v4"
    : > "$WORK/hosts.v6"
    : > "$WORK/wildcard.conf"
    chmod 644 "$WORK/hosts.v4" "$WORK/hosts.v6" "$WORK/wildcard.conf"
    if [ "$(nvram get sw_mode)" = "3" ]; then
        "$BIN/restart.sh" >/dev/null 2>&1
    else
        if [ -x /tmp/restart_dhcpd ]; then
            /tmp/restart_dhcpd >/dev/null 2>&1
        else
            killall dnsmasq 2>/dev/null
            sleep 1
            /usr/sbin/dnsmasq
        fi
    fi
    nvram set adblock_phase=paused
    nvram set adblock_progress=""
    nvram set adblock_status="paused (DNS filtering off)"
    nvram commit
    exit 0
fi

OLD_SIZE=0
[ -f "$DIR/hosts" ] && OLD_SIZE=$(wc -c < "$DIR/hosts")
OLD_GZ=0
[ -f "$DIR/hosts.gz" ] && OLD_GZ=$(wc -c < "$DIR/hosts.gz")
FREE=$(df -k /etc | awk 'NR==2 {print $4 * 1024}')
AVAIL=$((FREE + OLD_SIZE + OLD_GZ))
PERSISTED=0
if [ "$AVAIL" -gt $((GZ_SIZE + 65536)) ]; then
    rm -f "$DIR/hosts" "$DIR/hosts.gz"
    if cp "$WORK/hosts.gz.new" "$DIR/hosts.gz"; then
        chmod 644 "$DIR/hosts.gz"
        PERSISTED=1
    else
        rm -f "$DIR/hosts.gz"
        [ -f "$WORK/hosts.gz.bak" ] && cp "$WORK/hosts.gz.bak" "$DIR/hosts.gz"
        logger -t adblock "could not save hosts.gz; previous list restored"
    fi
else
    logger -t adblock "not enough /etc space for hosts.gz ($GZ_SIZE > $AVAIL)"
fi

# Swap in the new live lists.
mv "$WORK/hosts.v4.new" "$WORK/hosts.v4"
mv "$WORK/hosts.v6.new" "$WORK/hosts.v6"
cp -f "$DIR/wildcard.conf" "$WORK/wildcard.conf" 2>/dev/null || \
    : > "$WORK/wildcard.conf"
chmod 644 "$WORK/wildcard.conf"
rm -f "$WORK/hosts.gz.new" "$WORK/hosts.gz.bak"

nvram set adblock_phase=applying
nvram set adblock_progress="$LINES domains, loading DNS"

QLOG_LINES=0
[ -f "$QLOG" ] && QLOG_LINES=$(wc -l < "$QLOG")

if [ "$(nvram get adblock_enable)" != "0" ]; then
    APPLIED_OPTIONS_HASH=$(nvram get adblock_applied_options_hash)
    NEED_FULL_RESTART=0
    [ "$OPTIONS_HASH" != "$APPLIED_OPTIONS_HASH" ] && NEED_FULL_RESTART=1

    if [ "$(nvram get sw_mode)" = "3" ]; then
        if [ "$NEED_FULL_RESTART" = "1" ]; then
            "$BIN/restart.sh" || fail_update "update failed: DNS restart failed"
        elif [ -s "$PID" ] && kill -0 "$(cat "$PID")" 2>/dev/null; then
            kill -HUP "$(cat "$PID")" || fail_update "update failed: DNS reload failed"
        else
            "$BIN/restart.sh" || fail_update "update failed: DNS restart failed"
        fi
    else
        if [ "$NEED_FULL_RESTART" = "1" ]; then
            if [ -x /tmp/restart_dhcpd ]; then
                /tmp/restart_dhcpd || fail_update "update failed: DHCP/DNS restart failed"
            else
                killall dnsmasq 2>/dev/null
                sleep 1
                /usr/sbin/dnsmasq || fail_update "update failed: DNS start failed"
            fi
        elif pidof dnsmasq >/dev/null 2>&1; then
            killall -SIGHUP dnsmasq || fail_update "update failed: DNS reload failed"
        else
            if [ -x /tmp/restart_dhcpd ]; then
                /tmp/restart_dhcpd || fail_update "update failed: DHCP/DNS restart failed"
            else
                killall dnsmasq 2>/dev/null
                sleep 1
                /usr/sbin/dnsmasq || fail_update "update failed: DNS start failed"
            fi
        fi
    fi

    # Release the state lock while waiting for dnsmasq so a pause or disable
    # request is not blocked for up to four minutes.
    flock -u 8

    # Wait until the new IPv4 hosts file has actually been read.  A large list
    # takes tens of seconds on this CPU; reporting success before that leaves
    # a window where the UI says "done" but blocking is not active yet.
    i=0
    while [ "$i" -lt 240 ]; do
        if tail -n +$((QLOG_LINES + 1)) "$QLOG" 2>/dev/null |
                grep -q "read $WORK/hosts.v4 - "; then
            break
        fi
        sleep 2
        i=$((i + 2))
    done

    # dnsmasq reports the number of unique names it actually loaded.  Use that
    # as the displayed domain count instead of the raw line count.
    DNS_LINES=$(tail -n +$((QLOG_LINES + 1)) "$QLOG" 2>/dev/null |
        sed -n "s|.*read $WORK/hosts.v4 - \([0-9][0-9]*\) .*|\1|p" | tail -1)
    if [ -n "$DNS_LINES" ]; then
        LINES="$DNS_LINES"
    else
        echo "warning: DNS reload confirmation not seen within 240s"
    fi
fi

echo "saved: $PERSISTED ($(($(date +%s) - T0))s)"

# If settings changed while the update was running, the list we just built is
# from the snapshot.  Keep the dirty flag set so the UI asks for another run.
LIVE_HASH=$( { cat "$SOURCES"; echo '---'; cat "$DIR/custom.hosts"; echo '---'; cat "$DIR/custom.allow"; echo '---'; cat "$DIR/wildcard.conf"; echo '---'; cat "$DIR/options.conf"; echo '---'; cat "$DIR/doh.conf"; } | md5sum | cut -d' ' -f1)

# Do not overwrite a pause or disable action that completed while dnsmasq
# was reloading.  The last state-changing operation holds this lock.
flock -x 8 || fail_update "update failed: state lock error"
if [ "$(nvram get adblock_enable)" = "0" ]; then
    nvram set adblock_phase=disabled
    nvram set adblock_progress=""
    nvram set adblock_status="disabled"
    nvram commit
    exit 0
fi
PAUSE_NOW=$(nvram get adblock_pause_until)
case "$PAUSE_NOW" in ''|*[!0-9]*) PAUSE_NOW=0;; esac
if [ "$PAUSE_NOW" -gt "$(date +%s)" ] 2>/dev/null; then
    nvram set adblock_phase=paused
    nvram set adblock_progress=""
    nvram set adblock_status="paused (DNS filtering off)"
    nvram commit
    exit 0
fi

if [ "$LIVE_HASH" = "$CONFIG_HASH" ] && [ "$PERSISTED" = "1" ]; then
    DIRTY=0
    STATUS="$LINES domains, $(date '+%Y-%m-%d %H:%M')"
elif [ "$PERSISTED" = "1" ]; then
    DIRTY=1
    STATUS="$LINES domains; settings changed, update again"
else
    DIRTY=1
    STATUS="$LINES domains (not saved), $(date '+%Y-%m-%d %H:%M')"
fi
nvram set adblock_status="$STATUS"
nvram set adblock_source_status="$SRC_STATUS"
nvram set adblock_last_success="$(date '+%Y-%m-%d %H:%M')"
nvram set adblock_last_attempt="$(date '+%Y-%m-%d %H:%M') ok"
nvram set adblock_applied_hash="$CONFIG_HASH"
nvram set adblock_applied_options_hash="$OPTIONS_HASH"
nvram set adblock_config_dirty="$DIRTY"
nvram set adblock_phase=idle
nvram set adblock_progress=""
nvram commit
/sbin/mtd_storage.sh save >/dev/null 2>&1
echo "=== update finished: $LINES domains from $OK/$TOTAL sources ==="
logger -t adblock "updated: $LINES domains from $OK/$TOTAL sources"
