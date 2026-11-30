#!/bin/sh
# Fetch, verify and patch the pinned BusyBox source used by the main
# multi-call binary.  The patch set is applied once per source extraction;
# the stamp lives outside the source tree so "make distclean" does not
# cause patches to be skipped.
set -e

SRC=busybox-1.36.1
TAR=busybox-1.36.1.tar.bz2
URL="https://busybox.net/downloads/$TAR"
SHA256="b8cc24c9574d809e7279c3be349795c5d5ceb6fdf19ca709f80cde50e47de314"
PATCH_DIR="$PWD/patches"
STAMP="$PWD/.patches-applied"

PATCH_HASH=$(cat "$PATCH_DIR"/*.patch | sha256sum | cut -d' ' -f1)

if [ -d "$SRC" ] && [ -f "$STAMP" ] && [ "$(cat "$STAMP")" = "$PATCH_HASH" ]; then
	exit 0
fi

# A different patch set needs a clean tree.
rm -rf "$SRC"

if [ ! -f "$TAR" ]; then
	if command -v curl >/dev/null 2>&1; then
		curl -L --fail --max-time 300 -o "$TAR" "$URL"
	else
		wget -O "$TAR" "$URL"
	fi
fi

echo "$SHA256  $TAR" | sha256sum -c -
tar -xjf "$TAR"

for p in "$PATCH_DIR"/*.patch; do
	echo "Applying $(basename "$p")"
	patch -d "$SRC" -p1 -N --forward < "$p"
done

echo "$PATCH_HASH" > "$STAMP"
