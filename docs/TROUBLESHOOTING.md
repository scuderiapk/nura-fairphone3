# Troubleshooting

## `pmbootstrap` says "Work path not found"

The work tree must exist before `pmbootstrap chroot` can use it.
`scripts/build.sh` creates the three marker files itself (`version`,
`channels.cfg`, `workdir.cfg`). If you are doing it by hand, see
`docs/BUILD.md`.

## `pmbootstrap init` hangs or errors fetching mirrors

`init` is interactive and its mirror picker needs working TLS to
`postmarketos.org`. The build script avoids `init` entirely. If you ran
`init` and it left a half-made work tree, delete it and let `build.sh`
recreate it:

```sh
rm -rf "$WORK/edge"
```

## `apk add abuild` / `abuild-keygen` fails inside the chroot

The native chroot needs network access. Check that `/etc/resolv.conf` inside
`$EDGE_WORK/chroot_native` is present and that DNS works there. Re-running
`scripts/build.sh` is safe; it is idempotent.

## `apk index` says no packages, or install cannot find the kernel

The local package directory is `$EDGE_WORK/packages/edge/aarch64`. It must
contain the kernel `.apk` and a signed `APKINDEX.tar.gz`, and
`$EDGE_WORK/config_apk_keys/` must contain the public keys for both the
kernel package and the index. `scripts/build.sh` does all of this; if you do
it by hand, re-check those two directories.

## `fastboot -w` fails with "mke2fs failed"

Expected. `userdata` is not 4096-aligned, so `fastboot` cannot turn it into an
ext4 filesystem; this repo flashes a sparse image there instead. Use
`scripts/flash.sh`, not `fastboot -w`.

## `fastboot getvar` hangs

Known fastboot behaviour after an interrupted transfer. Unplug and replug the
USB cable (or reset the port), then `fastboot devices` again.

## The phone boots but has no sensors

Check, on the phone:

```sh
systemctl is-active snsregd
journalctl -u snsregd --no-pager -n 20
qrtr-lookup | grep -i registry
```

If `snsregd` restarts with `ModuleNotFoundError: No module named 'qrtrconst'`,
the overlay was not injected (or was injected without
`overlay/snsregd/usr/local/bin/qrtrconst.py`). Rebuild; `scripts/build.sh`
step 7 copies both files.

## The audio card exists but `alsaucm` says "no soundcards found"

The card is named `F3`; the UCM profile is named `Fairphone_3`. Use:

```sh
alsaucm -c Fairphone_3 list _verbs
```

If that fails, the UCM files under
`/usr/share/alsa/ucm2/{Fairphone,conf.d/Fairphone_3}` were not installed;
re-run the overlay step.

## SSH to `172.16.42.1` says "REMOTE HOST IDENTIFICATION HAS CHANGED"

The image generates fresh SSH host keys on first boot after every flash.
Remove the old entry and reconnect:

```sh
ssh-keygen -R 172.16.42.1
```

## The build works but the phone shows the wrong camera orientation

The front camera needs the VDIG rail (`gpio46`) high. Check:

```sh
systemctl is-active fp3-vdig.timer
cat /sys/kernel/debug/gpio | grep gpio46    # "out high"
```

## Nothing works and I want Android back

Flash a stock Fairphone 3 image with the official Fairphone flashing tool.
This repo only ever writes `userdata`; your `modem`, `vendor` and `persist`
partitions are untouched.
