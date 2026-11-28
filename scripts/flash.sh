#!/bin/bash
# Clean-wipe userdata and flash a built image with fastboot.
#
#   ./scripts/flash.sh <image>        # asks for confirmation
#   ./scripts/flash.sh -y <image>     # no prompt
#
# This ERASES userdata (everything on the phone).
set -euo pipefail

ASSUME_YES=0
if [ "${1:-}" = "-y" ] || [ "${1:-}" = "--yes" ]; then
    ASSUME_YES=1
    shift
fi
IMG=${1:?usage: flash.sh [-y] <image>}
[ -f "$IMG" ] || { echo "no such image: $IMG" >&2; exit 1; }
command -v fastboot >/dev/null || { echo "fastboot not found (install android-tools)" >&2; exit 1; }
fastboot devices | grep -q . || { echo "no device in fastboot mode" >&2; exit 1; }

if [ "$ASSUME_YES" != 1 ]; then
    printf 'This will ERASE userdata and flash:\n  %s\nType "yes" to continue: ' "$IMG"
    read -r ans
    [ "$ans" = yes ] || { echo "aborted"; exit 1; }
fi

fastboot erase userdata
fastboot flash userdata "$IMG"
fastboot reboot
echo "flashed; first boot takes a few minutes"
