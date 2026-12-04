#!/bin/sh

CONF=/etc/storage/dnsmasq/dnsmasq.conf

case "$(nvram get dhcp_filter_aaa)" in
    1)
        if ! grep -q '^filter-aaaa$' "$CONF" 2>/dev/null; then
            sed -i '/filter-aaaa/d' "$CONF" 2>/dev/null
            printf '%s\n' 'filter-aaaa' >> "$CONF"
        fi
        ;;
    *)
        if grep -q 'filter-aaaa' "$CONF" 2>/dev/null; then
            sed -i '/filter-aaaa/d' "$CONF"
        fi
        ;;
esac
