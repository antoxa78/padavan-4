SRC_NAME=busybox-1.36.1

all:
	./prepare.sh
	$(MAKE) -C $(SRC_NAME) clean
	$(MAKE) -j$(HOST_NCPU) -C $(SRC_NAME)

clean:
	[ ! -d $(SRC_NAME) ] || $(MAKE) -C $(SRC_NAME) distclean

romfs:
	$(MAKE) -C $(SRC_NAME) CONFIG_PREFIX=$(ROMFSDIR) install

