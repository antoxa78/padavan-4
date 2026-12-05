#!/bin/sh
#nvram set ntp_ready=0

mkdir -p /tmp/dnsmasq.dom
logger -t "autostart" "Created /tmp/dnsmasq.dom/ to prevent dnsmasq startup failure"

if [ "$(nvram get http_passwd)" = "admin" ]; then
	logger -t "autostart" "WARNING: default router admin password is in use"
fi
if [ "$(nvram get rt_wpa_psk)" = "1234567890" ] || [ "$(nvram get wl_wpa_psk)" = "1234567890" ]; then
	logger -t "autostart" "WARNING: default Wi-Fi PSK is in use"
fi

smartdns_conf="/etc/storage/smartdns_custom.conf"
dnsmasq_Conf="/etc/storage/dnsmasq/dnsmasq.conf"
smartdns_Ini="/etc/storage/smartdns_conf.ini"
sdns_port=$(nvram get sdns_port)
if [ -x /usr/bin/smartdns.sh ] && [ "$(nvram get sdns_enable)" = "1" ] ; then
   if [ -f "$smartdns_conf" ] ; then
       sed -i '/去广告/d' $smartdns_conf
       sed -i '/adbyby/d' $smartdns_conf
       sed -i '/no-resolv/d' "$dnsmasq_Conf"
       sed -i "/server=127.0.0.1#${sdns_port}/d" "$dnsmasq_Conf"
       sed -i '/port=0/d' "$dnsmasq_Conf"
       rm  -f "$smartdns_Ini"
   fi
logger -t "autostart" "Starting SmartDNS"
/usr/bin/smartdns.sh start
fi


logger -t "autostart" "Checking whether the router is connected to the Internet"
count=0
while :
do
	ping -c 1 -W 1 -q 1.1.1.1 1>/dev/null 2>&1
	if [ "$?" = "0" ]; then
		break
	fi
	sleep 5
	ping -c 1 -W 1 -q 8.8.8.8 1>/dev/null 2>&1
	if [ "$?" = "0" ]; then
		break
	fi
	sleep 5
	count=$((count+1))
	if [ $count -gt 18 ]; then
		break
	fi
done

if [ "$(nvram get pppoemwan_enable)" = "1" ] ; then
sleep 20
fi

if [ -x /usr/bin/adbyby.sh ] && [ "$(nvram get adbyby_enable)" = "1" ] ; then
logger -t "autostart" "Starting Adbyby Plus+"
/usr/bin/adbyby.sh start
fi

if [ -x /usr/bin/aliddns.sh ] && [ "$(nvram get aliddns_enable)" = "1" ] ; then
logger -t "autostart" "Starting AliDDNS"
/usr/bin/aliddns.sh start
fi

if [ -x /usr/bin/shadowsocks.sh ] && [ "$(nvram get ss_enable)" = "1" ] ; then
logger -t "autostart" "Starting proxy client"
/usr/bin/shadowsocks.sh start
fi

if [ -x /usr/bin/adguardhome.sh ] && [ "$(nvram get adg_enable)" = "1" ] ; then
logger -t "autostart" "Starting AdGuard Home"
/usr/bin/adguardhome.sh start
fi

if [ -x /usr/bin/zerotier.sh ] && [ "$(nvram get zerotier_enable)" = "1" ] ; then
logger -t "autostart" "Starting ZeroTier"
/usr/bin/zerotier.sh start
fi

if [ -x /usr/bin/ddnsto.sh ] && [ "$(nvram get ddnsto_enable)" = "1" ] ; then
logger -t "autostart" "Starting DDNS-to"
/usr/bin/ddnsto.sh start
fi

if [ -x /usr/bin/aliyundrive-webdav.sh ] && [ "$(nvram get aliyundrive_enable)" = "1" ] ; then
logger -t "autostart" "Starting Aliyun Drive"
/usr/bin/aliyundrive-webdav.sh start
fi

if [ -x /usr/bin/wireguard.sh ] && [ "$(nvram get wireguard_enable)" = "1" ] ; then
logger -t "autostart" "Starting WireGuard"
/usr/bin/wireguard.sh start
fi

# SQM is started once by rc through /usr/sbin/sqm/start.sh.

if [ -x /usr/bin/frp.sh ] && [ "$(nvram get frpc_enable)" = "1" ] ; then
logger -t "autostart" "Starting FRP client"
/usr/bin/frp.sh start
fi
