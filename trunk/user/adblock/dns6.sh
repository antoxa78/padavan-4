#!/bin/sh
# Drop plain IPv6 DNS from clients associated with this AP.
#
# The AP is an IPv4-only bridge.  ip6tables rules do not reliably see
# bridged IPv6 traffic when the host IPv6 stack is disabled, so enforce
# this at the bridge layer with a dedicated ebtables chain.
CHAIN=ADBLOCK_DNS6

ap_ifaces() {
    for p in /sys/class/net/ra*; do
        [ -e "$p" ] || continue
        i=${p##*/}
        case "$i" in
            ra[0-9]*|rai[0-9]*|rax[0-9]*) echo "$i" ;;
        esac
    done
}

remove_jump() {
    local_if=$1
    while ebtables -D FORWARD -p IPv6 -i "$local_if" -j "$CHAIN" 2>/dev/null; do
        :
    done
}

status() {
    ebtables -L "$CHAIN" 2>/dev/null | grep -q 'udp.*--ip6-dport 53.*DROP' || return 1
    ebtables -L "$CHAIN" 2>/dev/null | grep -q 'tcp.*--ip6-dport 53.*DROP' || return 1
    for i in $(ap_ifaces); do
        ebtables -L FORWARD 2>/dev/null | grep -q -- "-i $i -j $CHAIN" || return 1
    done
    return 0
}

remove() {
    for i in $(ap_ifaces); do
        remove_jump "$i"
    done
    ebtables -F "$CHAIN" 2>/dev/null
    ebtables -X "$CHAIN" 2>/dev/null
    return 0
}

apply() {
    modprobe ebtable_filter 2>/dev/null
    modprobe ebtables 2>/dev/null

    ebtables -N "$CHAIN" 2>/dev/null
    ebtables -F "$CHAIN" 2>/dev/null || return 1
    ebtables -A "$CHAIN" -p IPv6 --ip6-proto udp --ip6-dport 53 -j DROP || return 1
    ebtables -A "$CHAIN" -p IPv6 --ip6-proto tcp --ip6-dport 53 -j DROP || return 1

    for i in $(ap_ifaces); do
        remove_jump "$i"
        ebtables -I FORWARD 1 -p IPv6 -i "$i" -j "$CHAIN" || return 1
    done
}

sync() {
    if [ "$(nvram get sw_mode)" != "3" ] || \
            [ "$(nvram get adblock_dns6_block)" != "1" ]; then
        remove
        return 0
    fi
    status || apply
}

case "$1" in
    apply)  apply ;;
    sync)   sync ;;
    remove) remove ;;
    status) status ;;
    *)
        echo "usage: $0 apply|sync|remove|status" >&2
        exit 2
        ;;
esac
