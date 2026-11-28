SRC_NAME=wpa_supplicant-2.11
SRC_URL=https://w1.fi/releases/$(SRC_NAME).tar.gz
SRC_SHA256=912ea06f74e30a8e36fbb68064d6cdff218d8d591db0fc5d75dee6c81ac7fc0a
THISDIR = $(shell pwd)
WPA_DIR = $(SRC_NAME)/wpa_supplicant

all: download_test extract_test
	cp -f $(THISDIR)/config.def $(WPA_DIR)/.config
ifeq ($(CONFIG_FIRMWARE_INCLUDE_EAP_PEAP),y)
	echo CONFIG_EAP_TTLS=y >> $(WPA_DIR)/.config
	echo CONFIG_EAP_PEAP=y >> $(WPA_DIR)/.config
	echo CONFIG_EAP_MSCHAPV2=y >> $(WPA_DIR)/.config
else ifeq (,$(wildcard $(STAGEDIR)/lib/pkgconfig/openssl.pc))
	echo CONFIG_TLS=internal >> $(WPA_DIR)/.config
	echo CONFIG_CRYPTO=internal >> $(WPA_DIR)/.config
	echo CONFIG_INTERNAL_LIBTOMMATH=y >> $(WPA_DIR)/.config
	echo CONFIG_INTERNAL_RC4=y >> $(WPA_DIR)/.config
endif
	$(MAKE) -C $(WPA_DIR) EXTRA_CFLAGS="-fPIE" \
		LDFLAGS="$(LDFLAGS) -Wl,--gc-sections -pie"

download_test:
	( if [ ! -f $(SRC_NAME).tar.gz ]; then \
		wget -t5 --timeout=20 -O $(SRC_NAME).tar.gz $(SRC_URL); \
	fi ; \
	echo "$(SRC_SHA256)  $(SRC_NAME).tar.gz" | sha256sum -c - )

extract_test:
	( if [ ! -d $(SRC_NAME) ]; then \
		tar -xzf $(SRC_NAME).tar.gz; \
	fi )

clean:
	if [ -d $(WPA_DIR) ] ; then \
		$(MAKE) -C $(WPA_DIR) clean ; \
	fi

romfs:
	$(ROMFSINST) $(WPA_DIR)/wpa_cli /usr/sbin/wpa_cli
	$(ROMFSINST) $(WPA_DIR)/wpa_supplicant /usr/sbin/wpa_supplicant
