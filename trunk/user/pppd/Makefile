SRC_NAME=ppp-2.5.5
SRC_URL=https://download.samba.org/pub/ppp/$(SRC_NAME).tar.gz
SRC_SHA256=0ebbcfef906d16cfbb9cbdd19c0d92aa3df2fd8fdd29731f614c58d16a279aa5

.PHONY: all download_test extract_test config_test configure install clean romfs

CC ?= $(CROSS_COMPILE)gcc
AR ?= $(CROSS_COMPILE)ar
RANLIB ?= $(CROSS_COMPILE)ranlib
STRIP ?= $(CROSS_COMPILE)strip

PPP_CFLAGS = $(CPUFLAGS) -Os -fomit-frame-pointer -pipe $(filter-out -O% -fPIE,$(CFLAGS))
PPP_LDFLAGS = -Wl,-z,relro,-z,now,-z,noexecstack $(filter-out -pie,$(LDFLAGS))

all: download_test extract_test config_test
	$(MAKE) -C $(SRC_NAME)
	$(MAKE) -C $(SRC_NAME)/pppd clean
	$(MAKE) -C $(SRC_NAME)/pppd \
		CFLAGS="$(PPP_CFLAGS) -fPIE" \
		LDFLAGS="$(PPP_LDFLAGS) -pie -Wl,-E"

download_test:
	( if [ ! -f $(SRC_NAME).tar.gz ]; then \
		wget -t5 --timeout=20 -O $(SRC_NAME).tar.gz $(SRC_URL); \
	fi ; \
	echo "$(SRC_SHA256)  $(SRC_NAME).tar.gz" | sha256sum -c - )

extract_test:
	( if [ ! -d $(SRC_NAME) ]; then \
		tar xzf $(SRC_NAME).tar.gz; \
	fi ; \
	if ! grep -q 'PPP_HAVE_GETAUXVAL' $(SRC_NAME)/pppd/sys-linux.c; then \
		patch -d $(SRC_NAME) -p1 -i ../ppp-2.5.5-uclibc.patch; \
	fi ; \
	if [ ! -f $(SRC_NAME)/.warnings_patched ]; then \
		patch -d $(SRC_NAME) -p1 -i ../ppp-2.5.5-warnings.patch && \
			touch $(SRC_NAME)/.warnings_patched; \
	fi )

config_test:
	( if [ -f ./config_done ]; then \
		echo "the same configuration"; \
	else \
		make configure && touch config_done; \
	fi )

configure:
	( cd $(SRC_NAME) ; \
	CC="$(CC)" AR="$(AR)" RANLIB="$(RANLIB)" STRIP="$(STRIP)" \
	CFLAGS="$(PPP_CFLAGS)" LDFLAGS="$(PPP_LDFLAGS)" \
	./configure \
		--host=$(HOST_TARGET) \
		--build=x86_64-pc-linux-gnu \
		--prefix=/usr \
		--sysconfdir=/etc \
		--localstatedir=/var \
		--with-runtime-dir=/var/run \
		--with-plugin-dir=/usr/lib/pppd \
		--disable-eaptls \
		--disable-peap \
		--without-openssl \
		--disable-systemd \
		--disable-cbcp \
		--disable-multilink ; \
	)

install:
	@true

clean:
	if [ -f $(SRC_NAME)/Makefile ]; then \
		$(MAKE) -C $(SRC_NAME) clean ; \
	fi ; \
	rm -f config_done

romfs:
	$(ROMFSINST) -d $(SRC_NAME)/pppd/pppd /usr/sbin/pppd
	$(ROMFSINST) -d $(SRC_NAME)/pppd/plugins/pppoe/.libs/pppoe.so /usr/lib/pppd/rp-pppoe.so
	$(ROMFSINST) -d $(SRC_NAME)/pppd/plugins/pppol2tp/.libs/pppol2tp.so /usr/lib/pppd/pppol2tp.so
