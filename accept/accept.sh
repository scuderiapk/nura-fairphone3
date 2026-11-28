#!/bin/sh
# On-device acceptance test for the Nura FP3 image.
# Run ON THE PHONE:  sh accept.sh
# Root checks use passwordless sudo if available, else FP3_PASSWORD (default
# 147147, the documented build password).
pass=0; fail=0
ok()  { pass=$((pass+1)); printf 'PASS  %s\n' "$1"; }
no()  { fail=$((fail+1)); printf 'FAIL  %s\n' "$1"; }
chk() { if eval "$2" >/dev/null 2>&1; then ok "$1"; else no "$1"; fi; }

asroot() {
    if sudo -n true 2>/dev/null; then
        sudo -n "$@"
    else
        echo "${FP3_PASSWORD:-147147}" | sudo -S -p "" "$@"
    fi
}

chk "kernel release"          '[ "$(uname -r)" = "7.1.3-msm8953" ]'
chk "kernel pkg r34"          'apk list -I 2>/dev/null | grep -q "linux-postmarketos-qcom-msm8953-7.1.3-r34"'
chk "vdig timer active"       '[ "$(systemctl is-active fp3-vdig.timer)" = "active" ]'
chk "gpio46 out high"         'asroot grep -q "gpio46.*out high" /sys/kernel/debug/gpio'
chk "front 4-0010 bound"      '[ -e /sys/bus/i2c/devices/4-0010 ]'
chk "rear 3-0010 bound"       '[ -e /sys/bus/i2c/devices/3-0010 ]'
chk "video0-7"                '[ "$(ls /dev/video* 2>/dev/null | wc -l)" -ge 8 ]'
chk "18 v4l-subdevs"          '[ "$(ls /dev/v4l-subdev* 2>/dev/null | wc -l)" -ge 18 ]'
chk "media0"                  '[ -e /dev/media0 ]'
chk "audio card F3"           'grep -q "F3" /proc/asound/cards 2>/dev/null'
chk "VoiceMMode1 PCM"         'arecord -L 2>/dev/null | grep -q VoiceMMode1 || grep -q VoiceMMode1 /proc/asound/pcm'
chk "4 SSC sensors"           '[ "$(cat /sys/bus/iio/devices/iio:device*/name 2>/dev/null | grep -c qcom-smgr-)" -ge 4 ]'
chk "Sensor Registry"         'systemctl is-active snsregd | grep -q active'
chk "battery present"         '[ -e /sys/class/power_supply/pmi632-battery ]'
chk "boot free >= 100MB"      '[ "$(df -m /boot | awk "NR==2{print \$4}")" -ge 100 ]'
chk "extlinux present"        '[ -f /boot/extlinux/extlinux.conf ]'
chk "vmlinuz present"         '[ -f /boot/vmlinuz ]'

echo
echo "pass=$pass fail=$fail"
[ "$fail" -eq 0 ] && echo "RESULT: PASS" || { echo "RESULT: FAIL"; exit 1; }
