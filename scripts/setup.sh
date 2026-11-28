#!/bin/bash
# Check the host and fetch the one external build dependency (pmbootstrap).
set -euo pipefail

REPO=$(cd "$(dirname "$0")/.." && pwd)
WORK=${WORK:-$HOME/nura-fp3}
PMBOOTSTRAP=${PMBOOTSTRAP:-$WORK/pmbootstrap}
PMB_VERSION=${PMB_VERSION:-v3.12.1}
PMB_URL=${PMB_URL:-https://gitlab.postmarketos.org/postMarketOS/pmbootstrap.git}

say() { printf '%s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

say "== host tools"
missing=0
have() { command -v "$1" >/dev/null 2>&1 || [ -x "/sbin/$1" ] || [ -x "/usr/sbin/$1" ]; }
for t in git python3 tar sha256sum curl sudo losetup mountpoint; do
    if have "$t"; then
        say "ok   $t"
    else
        say "MISS $t"
        missing=1
    fi
done
# fastboot lives in android-tools / android-sdk-platform-tools
if have fastboot; then
    say "ok   fastboot"
else
    say "MISS fastboot (needed only to flash, not to build)"
fi
[ "$missing" -eq 0 ] || die "install the missing host tools first (see docs/REQUIREMENTS.md)"

say
say "== build work dir: $WORK"
mkdir -p "$WORK"

say "== pmbootstrap ($PMB_VERSION)"
if [ -f "$PMBOOTSTRAP/pmbootstrap.py" ]; then
    say "already present: $PMBOOTSTRAP"
else
    git clone --depth 1 --branch "$PMB_VERSION" "$PMB_URL" "$PMBOOTSTRAP"
fi

# pmbootstrap 3.12.1 still passes --rewrite-arch to apk, which apk 3 removed.
# Harmless no-op if the line is not present.
sed -i '/--rewrite-arch/d' "$PMBOOTSTRAP/pmb/build/other.py" 2>/dev/null || true

say
say "== inputs"
if ( cd "$REPO" && sha256sum -c artifacts/SHA256SUMS >/dev/null 2>&1 ); then
    say "ok   kernel package checksum"
else
    die "kernel package checksum mismatch (artifacts/)"
fi
[ -f "$REPO/pmaports/pmaports-main.tar.gz" ] || die "missing pmaports snapshot"
say "ok   pmaports snapshot"

say
say "Ready. Build with:"
say "    ./scripts/build.sh"
say "Then flash the printed IMAGE path with:"
say "    ./scripts/flash.sh <IMAGE>"
