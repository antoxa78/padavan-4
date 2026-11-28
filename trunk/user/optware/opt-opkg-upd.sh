#!/bin/sh

self_name="Entware"

# check /opt mounted
if ! grep -q /opt /proc/mounts ; then
	echo "ERROR! Directory \"/opt\" not mounted!"
	exit 1
fi

export PATH=/opt/sbin:/opt/bin:/usr/sbin:/usr/bin:/sbin:/bin
CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt
ENTWARE_URL=https://bin.entware.net/mipselsf-k3.4
OPKG=/opt/bin/opkg
OPKG_TMP=/tmp/entware_opkg
OPKG_SHA256=6c2b6b9d434a4aa7c9afd4f088425e8eddfb8ff0f613d977cfceaf69ddba0035

# Validate the package manager binary before installing it.  The package feed
# itself uses HTTPS; BusyBox wget validates the peer certificate in this build.
install_opkg() {
	rm -f "$OPKG_TMP"
	if [ ! -s "$CA_BUNDLE" ]; then
		logger -t "${self_name}" "FAILED! CA bundle is missing"
		return 1
	fi
	if ! curl --fail --silent --show-error --location \
			--proto '=https' --tlsv1.2 --cacert "$CA_BUNDLE" \
			--output "$OPKG_TMP" "$ENTWARE_URL/installer/opkg"; then
		logger -t "${self_name}" "FAILED! opkg download failed"
		rm -f "$OPKG_TMP"
		return 1
	fi
	if ! printf '%s  %s\n' "$OPKG_SHA256" "$OPKG_TMP" |
			sha256sum -c - >/dev/null 2>&1; then
		logger -t "${self_name}" "FAILED! opkg checksum mismatch"
		rm -f "$OPKG_TMP"
		return 1
	fi
	chmod 755 "$OPKG_TMP"
	mv -f "$OPKG_TMP" "$OPKG" || return 1
	return 0
}

setup_opkg_config() {
	cat > /opt/etc/opkg.conf <<EOF
src/gz entware $ENTWARE_URL
dest root /
lists_dir ext /opt/var/opkg-lists
arch all 100
arch mipsel-3x 150
arch mipsel-3.4 160
EOF
	chmod 644 /opt/etc/opkg.conf
}

harden_opkg_config() {
	if [ -f /opt/etc/opkg.conf ]; then
		sed -i 's#^src/gz entware http://#src/gz entware https://#' /opt/etc/opkg.conf
	else
		setup_opkg_config
	fi
}

# check opkg installed
if [ ! -x "$OPKG" ] ; then
	logger -t "${self_name}" "Installing entware opkg...."
	mkdir -p /opt/bin /opt/etc /opt/lib /opt/tmp /opt/var/lock
	if ! install_opkg; then
		exit 1
	fi
	setup_opkg_config
	logger -t "${self_name}" "Updating opkg packages list..."
	if ! "$OPKG" update; then
		logger -t "${self_name}" "FAILED! opkg update failed"
		exit 1
	fi
	logger -t "${self_name}" "Installing base packages..."
	if ! "$OPKG" install entware-opt; then
		logger -t "${self_name}" "FAILED! Base package installation failed"
		exit 1
	fi
	logger -t "${self_name}" "Congratulations!"
	logger -t "${self_name}" "If there are no errors above then Entware successfully initialized."
	logger -t "${self_name}" "Found a Bug? Please report at https://github.com/Entware/Entware/issues"
else
	# Migrate existing installations away from the legacy HTTP feed.
	harden_opkg_config
fi
