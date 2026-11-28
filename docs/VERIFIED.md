# Verification record

This file records the state that was actually built and tested, so a later
build can be compared against it. Update it whenever the pinned inputs or the
overlay change.

## Reference run

- **Date:** 2026-11-28
- **How:** a fresh work directory (empty `WORK`) and this
  repository's own `scripts/build.sh`, using the pinned pmaports snapshot and
  the pinned kernel package
  (`artifacts/linux-postmarketos-qcom-msm8953-7.1.3-r34.apk`, sha256
  `ad92237e8ffa8bfb0945004da17e0f093ef1e41f8fed4533146b316d34a73981`).
- **Flashing:** `fastboot erase userdata`, then
  `fastboot flash userdata qcom-msm8953.img` (sparse, ~3.2 GB), then reboot.
- **Acceptance:** `./scripts/verify.sh` on the booted phone:

```
pass=17 fail=0
RESULT: PASS
```

The whole cycle (fresh build, flash, acceptance) was run twice from the final
committed tree; both runs produced 17/17.

The 17 checks were: kernel release, kernel package r34, VDIG timer, gpio46 out
high, front camera `4-0010`, rear camera `3-0010`, 8 video nodes, 18 V4L
subdevices, media0, audio card `F3`, `VoiceMMode1` PCM, 4 `qcom-smgr-*` SSC
sensors, Sensor Registry active, battery, `/boot` free space, extlinux, and
`vmlinuz`.

## Observed on the device

```
kernel                     7.1.3-msm8953
Nura                       edge (VERSION_ID=edge)
kernel package             linux-postmarketos-qcom-msm8953-7.1.3-r34
device package             device-qcom-msm8953-16-r0
soc package                soc-qcom-msm8953-22-r0
firmware loader            msm-firmware-loader-1.9.0-r1
snsregd                    active
/usr/local/bin/qrtrconst.py present
qrtr Sensor Registry       271
qrtr Sensor Manager        256
IIO devices                qcom-smgr-accel, -gyro, -mag, -prox-light
                           + 2 PMIC ADCs
audio card                 F3 (Fairphone 3)
aplay devices              MultiMedia1, MultiMedia3, VoiceMMode1
UCM (card Fairphone_3)     HiFi, Voice Call
video nodes                8
v4l subdevices             18
i2c camera devices         3-0010, 4-0010
VDIG                       gpio46 = out high
units active               fp3-voiced, fp3-mic-select, fp3-vdig.timer
proximity                  udev PROXIMITY_NEAR_LEVEL=1570
```

## What was exercised

- `scripts/setup.sh` host checks and input checksums.
- `scripts/build.sh` from a fresh work directory: unpacking the pinned
  aports, bootstrapping `chroot_native` without an interactive
  `pmbootstrap init`, installing `abuild`, generating a signing key, indexing
  and signing the local package repository, `pmbootstrap install`, and the
  overlay injection.
- `scripts/flash.sh` (erase + sparse flash + reboot).
- `scripts/verify.sh` and `accept/accept.sh` (17/17).

## Not verified

- Only the reference hardware variant was tested (SDM632, S5KGM1SP rear,
  S5K4H7YX front, AW8898 amplifier).
- The build was run on one Linux machine; other distributions and a
  from-scratch clone of `pmbootstrap` via `setup.sh` were not exercised (the
  build used an existing `pmbootstrap` v3.12.1 checkout).
- `KERNEL_REBUILD=1` was not exercised, because the kernel source tarball is
  still private.
- Bit-for-bit reproducibility is not claimed: the rolling Nura mirror and the
  generated signing key make each build slightly different.
