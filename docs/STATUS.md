# fogo bring-up status (2026-12-25)

Device: Motorola Moto G 5G (2024), codename `fogo`, model XT2417-1,
SoC Qualcomm SM6375 (Snapdragon 695), WCN3990 Wi-Fi/BT combo.

Kernel: LineageOS `android_kernel_motorola_sm6375`,
`lineage-24.0`, base commit `c95c72eabbb837b13ce2f4c7bb0b82f96c05eb10`,
packaged as `linux-motorola-fogo` (5.4.302).

## Kernel patch series

| Patch | Purpose |
|---|---|
| `0001-power-supply-qpnp-smb5-mark-battery-supply.patch` | Mark smb5 `qcom_battery` power supply as `POWER_SUPPLY_TYPE_BATTERY`. |
| `0002-display-sde-balance-splash-runtime-pm-put.patch` | Balance the splash runtime-PM put so the display does not lose its power reference. |
| `0003-icnss2-wcn3990-wlan-firmware-bringup.patch` | WCN3990 WLFW handshake: send `host_cap` after `ind_register` for `ADRASTEA_DEVICE_ID` (0xabcd); download `bdwlan.bin` (BDF type 0) with fixed `total_size`/`file_id`; send `cal_report`; add FOGO-DBG logging. |
| `0004-audio-guard-afe-and-q6afe-buffer-allocation.patch` | Validate and reallocate AFE audio buffers on geometry changes; guard null/short buffers. |
| `0005-rmnet-ipa-associate-netdev-with-ipa-device.patch` | Attach `rmnet_ipa0` netdev to the IPA platform device so udev/ModemManager matches it via the `ipa` driver. |
| `0006-sound-control-synthesize-zero-on-unreadable-elements.patch` | Return zeroed values for unreadable vendor mixer controls instead of `-EPERM`, so ALSA control enumeration succeeds. |
| `0007-usb-gadget-configfs-fix-android-work-teardown.patch` | Cancel pending Android configfs work before freeing the gadget and fix error-path cleanup. |
| `0008-power-supply-fix-qcom-battery-psy-lookup-and-add-fogo-jeita.patch` | Fallback lookup for `qcom_battery`, skip invalid FCC votes, and add fogo JEITA/step-charging battery data. |
| `0009-bluetooth-qca-wcn3990-fogo-fixes.patch` | WCN3990/QUP serial flow-control and baud-change timing fixes, plus HCI command/adv-data handling corrections. |
| `0010-tty-msm-geni-serial-fix-baud-change-rx-timeout.patch` | Skip the stale-RX FIFO wait during a console baud-rate change to avoid 10 ms timeouts on ttyHS. |
| `0011-arm64-dts-fogo-add-wcn3990-bluetooth-serdev.patch` | Enable `qupv3_se1_4uart` and describe the WCN3990 Bluetooth serdev with its supplies and `max-speed = <3200000>`. |
| `0012-qcacld-fogo-probe-debug-instrumentation.patch` | Temporary `pr_err` breadcrumbs around `hdd_soc_probe()` / `__hdd_soc_probe()` to locate the current HDD probe `-1` failure. |

## Hardware status

| Area | Status | Notes |
|---|---|---|
| Boot / rootfs | Working | Flashed r11 boots as `5.4.302-moto #4-postmarketOS` from `boot_b`. Rootfs is postmarketOS on `userdata`; host reaches the phone over USB NCM at `172.16.42.1`. |
| Display / touch | Working | Display and ILITEK touch work; touch firmware is requested from initramfs via `ilitek_v3_mmi`. |
| USB networking | Working | CDC NCM gadget; host side needs the per-boot `enx...` interface brought up with `172.16.42.2/24`. |
| Bluetooth | WIP / verify | Driver, DT serdev node and WCN3990 speed-change fixes in place; verify pairing and cold-boot auto-retry. |
| Audio | WIP / verify | AFE buffer guards and mixer-control zero synthesis in place; verify playback/recording paths. |
| Battery / charging | WIP / verify | `qcom_battery` lookup fixed, fogo JEITA/step charging data added; verify battery percentage, charging state and JEITA behavior. |
| Modem subsystem | Online with manual bring-up | Requires `mmi_annotate` → `mmi_info` loaded, verbose `tqftpserv`, and a process holding `/dev/subsys_modem` open. With that, modem reaches `ONLINE` and no IPA/SMMU/modem panic occurred during the WLAN FW test. |
| SIM / eSIM / mobile data | Not yet verified | ModemManager is running; `rmnet_ipa0` exists but is DOWN. SIM/eSIM detection, APN and data bring-up still to do. |
| WLAN firmware (icnss2) | **Working** | r11 reaches `FW_READY` (`WLAN FW is ready: 0x587`). Log shows `host_cap ret=0`, `msa_mem_info ret=0`, `msa_ready ret=0`, `cap ret=0`, `hw_power_on ret=0`, BDF download `ret=0`, `cal_report ret=0`, then pin-connect and FW-ready indications. |
| WLAN host driver (qcacld) | **Blocked (WIP)** | `modprobe wlan` succeeds and creates `/dev/wlan` (`qcwlanstate`, major 482). Writing `ON` triggers `REGISTER_DRIVER`, but the HDD probe returns `-1` right after icnss enables its regulators (`vdd-cx-mx`, `vdd-1.8-xo`, `vdd-1.3-rfa`, `vdd-3.3-ch0`, `vdd-smps`), before any `probing driver`/HDD error log. Patch 0012 adds probe breadcrumbs; no `wlan0` yet. |
| CDSP | Offline | Stays `OFFLINING`; can be booted by writing `1` to `/sys/kernel/boot_cdsp/boot` if needed. |
| RTC / system clock | Broken (1970) | After boot `date` shows Jan 1970. Needs RTC/hwclock/chronyd/NTP investigation. |
| Flatpak / apps | Partial | Still to install/verify: `gnome-system-monitor` (task manager), `baobab` (disk utility), `gnome-terminal`, `timedatectl`, `iw`, `mbimcli`, Flatpak app store, Firefox. |

## Modem / WLAN bring-up sequence

1. After boot, ensure OpenRC services `pd-mapper`, `tqftpserv -d`, `rmtfs`
   and `ModemManager` are running.
2. Run `scripts/bring_modem.sh` as root:
   - loads `mmi_annotate` and `mmi_info`;
   - starts `/tmp/modem_hold.sh`, which opens `/dev/subsys_modem` and keeps it
     open;
   - waits for the modem subsystem to reach `ONLINE`.
3. Wait for icnss2 WLFW handshake and `WLAN FW is ready` (took ~154–158 s
   from boot on r11 when modem was brought online at ~153 s).
4. For Wi-Fi driver testing run `scripts/wlan-enable.sh`:
   - `modprobe wlan` (creates `/dev/wlan`);
   - `printf 'ON' > /dev/wlan` (calls `hdd_driver_load()` →
     `wlan_hdd_register_driver()` → `pld_register_driver()`);
   - observe icnss `REGISTER_DRIVER` and probe result in dmesg.

### Important modem safety rules

- Never bring the modem online without `mmi_annotate.ko` and `mmi_info.ko`
  loaded first.
- Always keep verbose `tqftpserv` (`-d`) running while the modem is up.
- Keep `/dev/subsys_modem` held open for the whole modem session.
- Leave the fatal `BUG()` in `ipa_qmi_service.c` unpatched.
- Avoid unnecessary hard resets and repeated modem/IPA panics; repeated panics
  can leave the partition needing ext4 recovery.

## Boot / flash safety

- Use TWRP read-only boot for raw `userdata` internal-storage backups.
- **Never run `fastboot flash userdata`** — it destroys the existing
  postmarketOS install/data.
- Keep stock `dtbo` unchanged for now.
- Test kernels are flashed to `boot_b` only.

## Known cold-boot issues to re-check

- Early firmware requests can miss before rootfs switch:
  `qca/crbtfw21.tlv` and `ipa_fws.mdt` were observed failing early and then
  succeeding after the rootfs was available. Verify whether firmware should be
  moved into the initramfs or loaded via a helper.
- Bluetooth may need an automatic retry after cold boot.
- Re-verify audio, Phosh, volume/power buttons, battery reporting and clean
  boot after the remaining changes.

## Next steps

1. Finish qcacld probe debugging (patch 0012 breadcrumbs) and get `wlan0` up,
   then test scan/connect.
2. Bring up SIM/eSIM detection, APN and mobile data through ModemManager/QMI.
3. Fix RTC/clock (NTP/chrony/hwclock).
4. Install and verify the remaining apps (terminal, Flatpak store, file
   browser, disk utility, Firefox, system monitor, `iw`, `mbimcli`).
5. Make modem + mmi module + tqftpserv + wlan bring-up persistent at boot.
6. Verify CDSP, audio, Phosh, buttons, battery and cold-boot reliability.
