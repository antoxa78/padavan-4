#!/bin/sh

# IAPP/802.11f/11r/11k is disabled for this deployment: it does not
# use multi-AP roaming.  Keep the neighbor/ARP tuning for Wi-Fi.
start() {
	killall -q ralinkiappd 2>/dev/null

	sysctl -wq net.ipv4.neigh.rai0.base_reachable_time_ms=10000
	sysctl -wq net.ipv4.neigh.rai0.delay_first_probe_time=1
	sysctl -wq net.ipv4.neigh.br0.base_reachable_time_ms=10000
	sysctl -wq net.ipv4.neigh.br0.delay_first_probe_time=1
	sysctl -wq net.ipv4.neigh.eth2.base_reachable_time_ms=10000
	sysctl -wq net.ipv4.neigh.eth2.delay_first_probe_time=1
	sysctl -wq net.ipv4.neigh.ra0.base_reachable_time_ms=10000
	sysctl -wq net.ipv4.neigh.ra0.delay_first_probe_time=1

	# Remove stale IAPP ACCEPT rules left by older builds.
	while iptables -D INPUT -i br0 -p tcp --dport 3517 -j ACCEPT 2>/dev/null; do :; done
	while iptables -D INPUT -i br0 -p udp --dport 3517 -j ACCEPT 2>/dev/null; do :; done
}

stop() {
	pid=`pidof ralinkiappd`
	if [ "$pid" != "" ]; then
		killall -q ralinkiappd
		sleep 1
		killall -q ralinkiappd
		sleep 1
	fi

	while iptables -D INPUT -i br0 -p tcp --dport 3517 -j ACCEPT 2>/dev/null; do :; done
	while iptables -D INPUT -i br0 -p udp --dport 3517 -j ACCEPT 2>/dev/null; do :; done
}

case "$1" in
	start)
		start
		;;
	stop)
		stop
		;;
	restart)
		stop
		start
		;;
	*)
		echo $"Usage: $0 {start|stop|restart}"
		;;
esac
