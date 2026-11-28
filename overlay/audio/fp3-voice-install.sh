#!/bin/sh
#
# FP3 call-audio userspace installer.
# Install UCM files, fp3-voiced, fp3-mic-select, unit files and the pulse
# fragment.  Backs up anything it overwrites to <file>.bak-fp3.  Intended to
# be run as root on the phone.
#

set -e

# Source directory where the files were staged as the user.
SRC=/home/user/fp3-voice

# Destination directories.
UCM_VERB=/usr/share/alsa/ucm2/Fairphone/fp3
UCM_CONF=/usr/share/alsa/ucm2/conf.d/Fairphone_3
BIN=/usr/local/bin
UNIT=/etc/systemd/system
PULSE=/etc/pulse/default.pa.d

# Helper: back up a file if it exists and no backup was made before.
backup() {
	if [ -e "$1" ] && [ ! -e "$1.bak-fp3" ]; then
		cp -a "$1" "$1.bak-fp3"
	fi
}

# UCM verb directory and files.
install -d -m755 "$UCM_VERB"
install -d -m755 "$UCM_CONF"

# Install the master config that registers both the HiFi and Voice Call verbs.
backup "$UCM_CONF/Fairphone_3.conf"
install -m644 "$SRC/Fairphone_3.conf" "$UCM_CONF/Fairphone_3.conf"

# Install the HiFi verb override (adds capture routing and all three outputs).
backup "$UCM_VERB/HiFi.conf"
install -m644 "$SRC/HiFi.conf" "$UCM_VERB/HiFi.conf"

# Install the Voice Call verb (call routing and ADSP voice front-end mixers).
backup "$UCM_VERB/VoiceCall.conf"
install -m644 "$SRC/VoiceCall.conf" "$UCM_VERB/VoiceCall.conf"

# Install the python3 call daemon.
backup "$BIN/fp3-voiced"
install -m755 "$SRC/fp3-voiced" "$BIN/fp3-voiced"

# Install the microphone selection helper.
backup "$BIN/fp3-mic-select"
install -m755 "$SRC/fp3-mic-select" "$BIN/fp3-mic-select"

# Install systemd units for both services.
backup "$UNIT/fp3-voiced.service"
install -m644 "$SRC/fp3-voiced.service" "$UNIT/fp3-voiced.service"

backup "$UNIT/fp3-mic-select.service"
install -m644 "$SRC/fp3-mic-select.service" "$UNIT/fp3-mic-select.service"

# Install the pulseaudio fragment that loads the raw ALSA mic source.
install -d -m755 "$PULSE"
backup "$PULSE/90-fp3-mic.pa"
install -m644 "$SRC/90-fp3-mic.pa" "$PULSE/90-fp3-mic.pa"

# Reload systemd so the new units are visible.
systemctl daemon-reload

# Make sure the stock q6voiced daemon does not auto-start on next boot.
systemctl disable --now q6voiced.service || true

# Enable and start the FP3 call daemon and the mic selection service.
systemctl enable fp3-voiced.service
systemctl start fp3-voiced.service
systemctl enable fp3-mic-select.service
systemctl start fp3-mic-select.service

# Pick the handset mic as the default capture source.
fp3-mic-select handset || true

# Show the installed UCM verbs.
echo "--- alsaucm verbs ---"
alsaucm -c Fairphone_3 list _verbs

# Show how many voice mixer controls are visible on the card.
echo "--- voice mixer control count ---"
amixer -c 0 scontrols | grep -c 'Voice Mixer'
