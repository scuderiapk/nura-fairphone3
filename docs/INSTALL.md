# Install

## Before you start

- Back up anything on the phone. **Flashing erases `userdata`.**
- Make sure the bootloader is unlocked. (Fairphone publishes the unlock
  procedure; it voids the warranty and wipes the phone.)
- Keep the stock `modem`, `vendor` and `persist` partitions. Do not flash
  anything over them.
- You need `fastboot` on the host and a USB **data** cable.

## Enter fastboot

- Power off, then hold **Volume Down + Power** until the bootloader screen
  appears, or
- from a running Android/Nura: `adb reboot bootloader`.

Check that the host sees it:

```sh
fastboot devices
```

## Flash the image

Build it first (see `BUILD.md`), then:

```sh
./scripts/flash.sh /path/to/qcom-msm8953.img
```

or, equivalently:

```sh
fastboot erase userdata
fastboot flash userdata /path/to/qcom-msm8953.img
fastboot reboot
```

The image is ~3.2 GB and is sent as four sparse chunks; the erase + flash
takes a few minutes.

> The `userdata` partition is 52,335,451,648 bytes, which is not a multiple of
> 4096. That is fine for a sparse image of this size. `fastboot -w` will erase
> `userdata` and then fail at `mke2fs`; that failure is expected and harmless
> — do not try to fix it.

## First boot

The first boot takes a few minutes (it regenerates SSH host keys and resizes
the filesystem).

Log in as:

- user: **`user`**
- password: **`147147`** (the default build password; change it with `passwd`)

Then connect to Wi-Fi in the Phosh settings.

The image contains **no** Wi-Fi credentials, SSH keys or machine-id; they are
generated on first boot.

## Recovery

If the phone does not boot:

1. Hold **Power** for ~10 seconds to force a reboot.
2. To reach the bootloader again: **Volume Down + Power**.
3. To go back to Android, flash a stock Fairphone image with the official
   flashing tool (this repo does not touch the other partitions, but a stock
   restore is the safe reset).

The bootloader menu on this device is provided by `lk2nd`; if it is missing,
re-flash it with `fastboot flash boot lk2nd.img` (the file is not shipped in
this repo; take it from the Nura/pmaports device package or the installer
release).

## Uninstall

Flashing a stock Fairphone image with the official tool restores Android. This
repo never writes the `modem`, `vendor` or `persist` partitions, so your
calibration and modem firmware survive.
