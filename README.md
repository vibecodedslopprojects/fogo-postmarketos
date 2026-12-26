# postmarketOS bring-up for Motorola Moto G 5G (2024) — `fogo`

Working repo for porting postmarketOS to the Motorola Moto G 5G 2024
(`fogo`, XT2417-1, SM6375/SD695). It contains the downstream pmaports device
packages, the kernel patch set, and the bring-up helper scripts used on the
phone.

The phone backup, proprietary firmware blobs, and boot images are **not**
included in this repo.

## Contents

- `pmaports/device/downstream/device-motorola-fogo/` — device package,
  `deviceinfo`, kernel cmdline, initramfs module list and hook.
- `pmaports/device/downstream/firmware-motorola-fogo/` — package that fetches
  the required proprietary firmware from `TheMuppets/proprietary_vendor_motorola_fogo`.
- `pmaports/device/downstream/linux-motorola-fogo/` — kernel package based on
  LineageOS `android_kernel_motorola_sm6375` at
  `c95c72eabbb837b13ce2f4c7bb0b82f96c05eb10`, `config-motorola-fogo.aarch64`,
  and the current 12-patch bring-up series.
- `build-fogo-kernel.sh` — host-side incremental kernel build helper through
  the pmbootstrap native chroot + Clang 18 toolchain.
- `scripts/bring_modem.sh` — safe modem bring-up helper (loads
  `mmi_annotate`/`mmi_info`, holds `/dev/subsys_modem` open).
- `scripts/wlan-enable.sh` — loads `wlan.ko` and writes `ON` to `/dev/wlan`
  to trigger qcacld registration/probe; prints diagnostics.
- `rootfs/etc/conf.d/tqftpserv` — enables verbose `tqftpserv -d`.
- `docs/STATUS.md` — current hardware bring-up state, known gaps and notes.

## Current state

The **r11** kernel reaches WLAN firmware `FW_READY` (`0x587`) on the WCN3990
and completes the BDF download / calibration report handshake. The remaining
blocker is qcacld host driver probe: `modprobe wlan` creates `/dev/wlan`
(major 482), writing `ON` posts `REGISTER_DRIVER`, but the HDD probe currently
returns `-1`. Patch `0012` adds probe breadcrumbs for the next debug step.

See [`docs/STATUS.md`](docs/STATUS.md) for the full status table, modem safety
requirements and remaining tasks (SIM/eSIM/data, RTC/clock, apps, audio,
Phosh, buttons, battery verification and cold-boot checks).

## Building

### 1. Package build through pmbootstrap

Copy the three directories under `pmaports/device/downstream/` into your
pmaports checkout at the same paths, then build:

```sh
pmbootstrap build linux-motorola-fogo
pmbootstrap build firmware-motorola-fogo
pmbootstrap build device-motorola-fogo
```

The package APKBUILD pins the upstream kernel commit and validates all patch
sha512 checksums; `pmbootstrap checksum linux-motorola-fogo` can regenerate
them after edits.

The tested pmaports baseline is commit
`367f5ee` (`main/postmarketos-duranium: fix FactoryReset key, remove repart.d/esp`).

### 2. Incremental local kernel build

Set up the persistent pmbootstrap native chroot once, then use:

```sh
./build-fogo-kernel.sh Image            # kernel only
./build-fogo-kernel.sh modules          # modules (e.g. wlan.ko)
./build-fogo-kernel.sh Image modules dtbs
```

Override paths with `SRC=...`, `CH=...`, `JOBS=...` if needed. The default
build version is `4-postmarketOS`; the flashed r11 image was built with that
version on 2026-12-25.

### 3. Flashing notes

- Boot image is header v3, kernel-only, 4096-byte pages, empty cmdline in the
  tested direct-build flow; the device package carries the full cmdline for
  normal pmOS installs.
- Flash only to `boot_b` while testing:
  `fastboot flash boot_b <boot.img>`.
- **Never run `fastboot flash userdata`.** For internal-storage backup use
  TWRP booted read-only and read raw `userdata`.
- Keep `dtbo` stock unless a change is explicitly required.

## Modem safety

Before bringing the modem online, always:

1. Load `mmi_annotate` and then `mmi_info`.
2. Ensure verbose `tqftpserv` is running (`-d`, `/etc/conf.d/tqftpserv`).
3. Hold `/dev/subsys_modem` open (`scripts/bring_modem.sh`).

Do not patch out the fatal `BUG()` in `ipa_qmi_service.c`. Avoid unnecessary
hard resets and repeated modem/IPA panics; repeated panics can force an ext4
recovery.

## Rootfs config

```sh
install -Dm644 rootfs/etc/conf.d/tqftpserv /etc/conf.d/tqftpserv
rc-service tqftpserv restart
```

## Licensing

- Kernel changes: GPL-2.0-only, matching the upstream kernel and the
  `linux-motorola-fogo` package.
- Device package metadata and helper scripts: MIT, matching the device
  package's declared license.
