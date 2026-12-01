CFLAGS += -D_GNU_SOURCE -std=gnu99 -Os -Wall -Wextra
CFLAGS += -Wno-unused-parameter -I. -Isrc
LDFLAGS += -lresolv

TARGET = odhcp6c
SOURCES = src/config.c src/dhcpv6.c src/odhcp6c.c src/ra.c src/script.c \
	  libubox/md5.c
OBJS = $(SOURCES:.c=.o)

all: $(TARGET)

$(TARGET): $(OBJS)
	$(CC) $(CFLAGS) -o $@ $(OBJS) $(LDFLAGS)

.c.o:
	$(CC) $(CFLAGS) -c -o $@ $<

clean:
	rm -f $(OBJS) $(TARGET)

romfs:
	$(ROMFSINST) -p +x $(TARGET) /sbin/odhcp6c
