#!/bin/sh
# Fetch the pinned BusyBox source used by the main multi-call binary.
set -e

SRC=busybox-1.36.1
TAR=busybox-1.36.1.tar.bz2
URL="https://busybox.net/downloads/$TAR"
SHA256="b8cc24c9574d809e7279c3be349795c5d5ceb6fdf19ca709f80cde50e47de314"

[ -d "$SRC" ] && exit 0

if [ ! -f "$TAR" ]; then
	if command -v curl >/dev/null 2>&1; then
		curl -L --fail --max-time 300 -o "$TAR" "$URL"
	else
		wget -O "$TAR" "$URL"
	fi
fi

echo "$SHA256  $TAR" | sha256sum -c -
tar -xjf "$TAR"
