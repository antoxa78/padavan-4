#!/bin/sh

self_name="opt-ipkg-upd.sh"

# Optware's legacy feed is HTTP-only and its packages have no signature
# verification.  Installing or updating it can execute attacker-controlled
# code as root, so use the verified Entware installer instead.
logger -t "${self_name}" "Optware is disabled: its feed is unauthenticated; use Entware instead"
echo "Optware is disabled because its package feed is unauthenticated." >&2
exit 1
