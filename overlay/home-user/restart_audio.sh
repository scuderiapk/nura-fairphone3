#!/bin/sh
export XDG_RUNTIME_DIR=/run/user/10000
export DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/10000/bus
systemctl --user restart wireplumber pipewire pipewire-pulse
sleep 3
echo "=== aplay -l ==="
aplay -l
echo "=== wpctl status ==="
wpctl status
echo "=== pactl sinks ==="
pactl list short sinks
