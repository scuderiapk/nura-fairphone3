#!/bin/bash
# Inject the FP3 userspace overlay into a built image.
# Usage: inject-overlay.sh <image> [overlay-dir]
set -euo pipefail

IMG=${1:?usage: inject-overlay.sh <image> [overlay-dir]}
OVL=${2:-$(cd "$(dirname "$0")/../overlay" && pwd)}
[ -f "$IMG" ] || { echo "missing image: $IMG" >&2; exit 1; }
command -v sudo >/dev/null || { echo "sudo required" >&2; exit 1; }

L=$(sudo losetup -Pf --show "$IMG")
M=$(mktemp -d)
cleanup() {
    sudo umount "$M" 2>/dev/null || true
    sudo losetup -d "$L" 2>/dev/null || true
    rmdir "$M" 2>/dev/null || true
}
trap cleanup EXIT
sudo mount "${L}p2" "$M"
R=$M

# --- audio: UCM profiles + call/mic daemons ---
sudo install -Dm644 "$OVL/audio/ucm-conf-Fairphone_3/Fairphone_3.conf" "$R/usr/share/alsa/ucm2/conf.d/Fairphone_3/Fairphone_3.conf"
sudo install -Dm644 "$OVL/audio/ucm-Fairphone/fp3/HiFi.conf" "$R/usr/share/alsa/ucm2/Fairphone/fp3/HiFi.conf"
sudo install -Dm644 "$OVL/audio/ucm-Fairphone/fp3/VoiceCall.conf" "$R/usr/share/alsa/ucm2/Fairphone/fp3/VoiceCall.conf"
sudo install -Dm755 "$OVL/audio/fp3-voiced" "$R/usr/local/bin/fp3-voiced"
sudo install -Dm755 "$OVL/audio/fp3-mic-select" "$R/usr/local/bin/fp3-mic-select"
sudo install -Dm644 "$OVL/audio/fp3-voiced.service" "$R/etc/systemd/system/fp3-voiced.service"
sudo install -Dm644 "$OVL/audio/fp3-mic-select.service" "$R/etc/systemd/system/fp3-mic-select.service"
sudo install -Dm644 "$OVL/audio/90-fp3-mic.pa" "$R/etc/pulse/default.pa.d/90-fp3-mic.pa"
sudo mkdir -p "$R/etc/systemd/system/multi-user.target.wants"
sudo ln -sf /etc/systemd/system/fp3-voiced.service "$R/etc/systemd/system/multi-user.target.wants/fp3-voiced.service"
sudo ln -sf /etc/systemd/system/fp3-mic-select.service "$R/etc/systemd/system/multi-user.target.wants/fp3-mic-select.service"
sudo rm -f "$R/etc/systemd/system/multi-user.target.wants/q6voiced.service"

# --- sensors ---
sudo install -Dm644 "$OVL/sensors/smgr.conf" "$R/etc/modules-load.d/smgr.conf"
sudo install -Dm644 "$OVL/sensors/90-fp3-proximity.rules" "$R/etc/udev/rules.d/90-fp3-proximity.rules"
sudo install -Dm644 "$OVL/sensors/91-fp3-accel-poll.rules" "$R/etc/udev/rules.d/91-fp3-accel-poll.rules"
sudo install -Dm644 "$OVL/sensors/61-fp3-sensor.hwdb" "$R/etc/udev/hwdb.d/61-fp3-sensor.hwdb"

# --- camera VDIG (gpio46) ---
sudo install -Dm755 "$OVL/fp3-vdig" "$R/usr/local/sbin/fp3-vdig"
sudo install -Dm644 "$OVL/fp3-vdig.service" "$R/etc/systemd/system/fp3-vdig.service"
sudo install -Dm644 "$OVL/fp3-vdig.timer" "$R/etc/systemd/system/fp3-vdig.timer"
sudo mkdir -p "$R/etc/systemd/system/timers.target.wants"
sudo ln -sf /etc/systemd/system/fp3-vdig.timer "$R/etc/systemd/system/timers.target.wants/fp3-vdig.timer"

# --- convenience scripts for the user ---
sudo install -Dm755 "$OVL/audio/fp3-voice-install.sh" "$R/home/user/fp3-voice-install.sh"
sudo mkdir -p "$R/home/user/fp3-voice"
sudo cp -a "$OVL/audio/fp3-voice/." "$R/home/user/fp3-voice/"
sudo cp -a "$OVL/home-user/." "$R/home/user/" 2>/dev/null || true
sudo chown -R 10000:10000 "$R/home/user" 2>/dev/null || true

# --- Sensor Registry daemon (this is what makes the sensors enumerate) ---
sudo install -Dm755 "$OVL/snsregd/usr/local/bin/snsregd.py" "$R/usr/local/bin/snsregd.py"
sudo install -Dm644 "$OVL/snsregd/usr/local/bin/qrtrconst.py" "$R/usr/local/bin/qrtrconst.py"
sudo mkdir -p "$R/etc/sns-reg.d"
sudo cp -a "$OVL/snsregd/etc/sns-reg.d/." "$R/etc/sns-reg.d/"
sudo install -Dm644 "$OVL/snsregd/etc/systemd/system/snsregd.service" "$R/etc/systemd/system/snsregd.service"
sudo ln -sf /etc/systemd/system/snsregd.service "$R/etc/systemd/system/multi-user.target.wants/snsregd.service"

echo "overlay injected into $IMG"
