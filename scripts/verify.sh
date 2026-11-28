#!/bin/bash
# Run the on-device acceptance test over USB networking.
# The phone must be booted and reachable on 172.16.42.1 (USB NCM).
set -euo pipefail

HERE=$(cd "$(dirname "$0")/.." && pwd)
PASSWORD=${PASSWORD:-147147}
ASKPASS=$(mktemp)
trap 'rm -f "$ASKPASS"' EXIT
printf '#!/bin/sh\necho %s\n' "$PASSWORD" > "$ASKPASS"
chmod +x "$ASKPASS"
export SSH_ASKPASS=$ASKPASS SSH_ASKPASS_REQUIRE=force DISPLAY=:0

for IF in $(ip -br link 2>/dev/null | awk '/enx/{print $1}'); do
    sudo ip link set "$IF" up 2>/dev/null || true
    sudo ip addr add 172.16.42.2/16 dev "$IF" 2>/dev/null || true
done

echo "waiting for the phone (172.16.42.1)..."
reachable=0
for _ in $(seq 1 60); do
    if ping -c1 -W1 172.16.42.1 >/dev/null 2>&1; then reachable=1; break; fi
    sleep 1
done
[ "$reachable" = 1 ] || { echo "phone not reachable on 172.16.42.1 (is it booted and connected by USB?)" >&2; exit 1; }

ssh-keygen -R 172.16.42.1 >/dev/null 2>&1 || true
scp -q -o StrictHostKeyChecking=accept-new -o PreferredAuthentications=password -o PubkeyAuthentication=no \
    "$HERE/accept/accept.sh" "user@172.16.42.1:/tmp/accept.sh"
ssh -o StrictHostKeyChecking=accept-new -o PreferredAuthentications=password -o PubkeyAuthentication=no \
    "user@172.16.42.1" 'sh /tmp/accept.sh'
