SRC_NAME=curl-8.16.0
SRC_URL=https://curl.se/download/curl-8.16.0.tar.xz
SRC_SHA256=40c8cddbcb6cc6251c03dea423a472a6cea4037be654ba5cf5dec6eb2d22ff1d

LDFLAGS += -Wl,-rpath-link=$(STAGEDIR)/lib

all: download_test extract_test config_test
	# Force reinstall when the library is rebuilt, so the image does not
	# keep a stale libcurl from stage/.
	rm -f $(STAGEDIR)/.installed_libcurl
	$(MAKE) -j$(HOST_NCPU) -C $(SRC_NAME)

download_test:
	( if [ ! -f $(SRC_NAME).tar.xz ]; then \
		wget -t5 --timeout=20 -O $(SRC_NAME).tar.xz $(SRC_URL); \
	fi ; \
	echo "$(SRC_SHA256)  $(SRC_NAME).tar.xz" | sha256sum -c - )

extract_test:
	( if [ ! -d $(SRC_NAME) ]; then \
		tar xf $(SRC_NAME).tar.xz; \
		sed -i 's/^SUBDIRS = lib docs src scripts/SUBDIRS = lib src scripts/' $(SRC_NAME)/Makefile.am $(SRC_NAME)/Makefile.in; \
		sed -i 's/^DIST_SUBDIRS = .*/DIST_SUBDIRS = $$(SUBDIRS) tests packages include/' $(SRC_NAME)/Makefile.am $(SRC_NAME)/Makefile.in; \
		sed -i '/(cd docs/d' $(SRC_NAME)/Makefile.am $(SRC_NAME)/Makefile.in; \
	fi )

config_test:
	( if [ -f ./config_done ]; then \
		echo "the same configuration"; \
	else \
		make configure && touch config_done; \
	fi )

configure:
	( cd $(SRC_NAME) ; \
	./configure \
		--prefix=$(STAGEDIR) \
		--enable-static \
		--enable-shared \
		$(if $(CONFIG_IPV6),--enable-ipv6,--disable-ipv6) \
		--disable-gopher \
		--disable-ldap \
		--disable-ldaps \
		--disable-rtsp \
		--disable-telnet \
		--disable-tftp \
		--disable-smtp \
		--disable-pop3 \
		--disable-imap \
		--disable-sspi \
		--disable-dict \
		--disable-ftp \
		--disable-file \
		--disable-ipfs \
		--disable-mqtt \
		--disable-smb \
		--disable-websockets \
		--disable-proxy \
		--disable-http-auth \
		--disable-ares \
		--disable-debug \
		--disable-curldebug \
		--disable-manual \
		--disable-docs \
		--disable-verbose \
		--disable-tls-srp \
		--disable-libcurl-option \
		--disable-threaded-resolver \
		--without-ca-bundle \
		--without-libidn2 \
		--without-libpsl \
		--without-libssh2 \
		--with-zlib=$(STAGEDIR) \
		--with-ssl=$(STAGEDIR) \
		--host=$(HOST_TARGET) \
		--build=$(HOST_BUILD) ; \
	)

clean:
	if [ -f $(SRC_NAME)/Makefile ] ; then \
		$(MAKE) -C $(SRC_NAME) clean ; \
	fi ; \
	rm -f config_done

install:
	rm -f $(DESTDIR)/lib/libcurl.so*
	$(MAKE) -C $(SRC_NAME) install DESTDIR=""

romfs:
ifeq ($(CONFIG_FIRMWARE_INCLUDE_CURL),y)
	$(ROMFSINST) -d $(DESTDIR)/bin/curl /usr/bin/curl
endif
	cp -fP $(DESTDIR)/lib/libcurl.so* $(ROMFSDIR)/lib
