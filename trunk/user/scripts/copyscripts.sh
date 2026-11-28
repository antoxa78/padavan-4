#!/bin/sh

mkdir -p /etc/ssl
tar -xzf /etc_ro/certs.tgz -C /etc/ssl || logger -t copyscripts "failed to extract CA certificates"

copy_default() {
	src="/etc_ro/$1"
	dst="/etc/storage/$1"

	# Optional plugins are omitted from builds that do not enable them.
	[ -f "$src" ] || return 0
	[ -e "$dst" ] && return 0
	cp -f "$src" "$dst" && chmod "$2" "$dst"
}

for entry in \
	"koolproxy_rules_script.sh 755" \
	"koolproxy_rules_list.sh 755" \
	"ad_config_script.sh 755" \
	"frp_script.sh 755" \
	"caddy_script.sh 755" \
	"smartdns_address.conf 755" \
	"smartdns_blacklist-ip.conf 755" \
	"smartdns_whitelist-ip.conf 755" \
	"smartdns_custom.conf 755" \
	"ddns_script.sh 755" \
	"adbyby_adblack.sh 755" \
	"adbyby_adesc.sh 755" \
	"adbyby_adhost.sh 755" \
	"adbyby_host.sh 755" \
	"adbyby_blockip.sh 755" \
	"adbyby_rules.sh 755" \
	"ss_dlink.sh 755" \
	"ss_dom.sh 755" \
	"uss_dom.sh 755" \
	"ss_ip.sh 755" \
	"ss_lan_bip.sh 755" \
	"ss_lan_gmip.sh 755" \
	"ss_lan_ip.sh 755" \
	"ss_wan_ip.sh 755"
do
	set -- $entry
	copy_default "$1" "$2"
done

if [ -f /etc_ro/oversea_list.conf ] &&
		[ ! -f /etc/storage/dnsmasq.oversea/oversea_list.conf ]; then
	mkdir -p /etc/storage/dnsmasq.oversea
	cp -f /etc_ro/oversea_list.conf /etc/storage/dnsmasq.oversea/
	chmod 755 /etc/storage/dnsmasq.oversea/oversea_list.conf
fi

if [ -f /etc_ro/gfwlist_list.conf ] &&
		[ ! -f /etc/storage/gfwlist/gfwlist_list.conf ]; then
	mkdir -p /etc/storage/gfwlist
	cp -f /etc_ro/gfwlist_list.conf /etc/storage/gfwlist/
	chmod 755 /etc/storage/gfwlist/gfwlist_list.conf
fi
