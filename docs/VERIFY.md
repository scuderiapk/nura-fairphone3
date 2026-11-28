# Verify the build

`scripts/verify.sh` copies `accept/accept.sh` to the booted phone over USB
networking (`172.16.42.1`) and runs it. It expects the phone to be connected by
USB and already booted into Nura.

```sh
./scripts/verify.sh
```

The test logs in as `user` with the build password (`147147` by default;
override with `PASSWORD=...`). It checks:

| Check | Expected |
|-------|----------|
| kernel release | `7.1.3-msm8953` |
| kernel package | `linux-postmarketos-qcom-msm8953-7.1.3-r34` |
| `fp3-vdig.timer` | active |
| VDIG GPIO | `gpio46` = `out high` |
| front camera | i2c device `4-0010` bound |
| rear camera | i2c device `3-0010` bound |
| video nodes | at least 8 `/dev/video*` |
| camera subdevices | at least 18 `/dev/v4l-subdev*` |
| media controller | `/dev/media0` |
| audio card | `F3` in `/proc/asound/cards` |
| call audio | `VoiceMMode1` PCM present |
| SSC sensors | at least 4 IIO devices |
| battery | `pmi632-battery` present |
| `/boot` free | at least 100 MB |
| bootloader config | `/boot/extlinux/extlinux.conf` and `/boot/vmlinuz` |

A summary line ends with `RESULT: PASS` or `RESULT: FAIL`.

## Manual spot checks

On the phone:

```sh
systemctl is-active snsregd            # active
qrtr-lookup | grep -i registry         # Sensor Registry service
ls /sys/bus/iio/devices/iio:device*    # qcom-smgr-{accel,gyro,mag,prox-light}
cat /proc/asound/cards                 # card F3
alsaucm -c Fairphone_3 list _verbs     # HiFi, Voice Call
```
