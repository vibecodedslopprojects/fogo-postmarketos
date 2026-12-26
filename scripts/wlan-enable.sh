#!/bin/sh
# Trigger qcacld Wi-Fi driver load on fogo.
#
# Sequence:
#   1. modprobe wlan creates /dev/wlan (major 482) and the HDD state cdev.
#   2. Writing "ON" to /dev/wlan calls hdd_driver_load(), which registers
#      the qcacld driver with icnss2.
#   3. icnss2 must already have reached FW_READY (server_arrive + host_cap +
#      BDF download + cal_report), then calls the driver probe.
#
# Run as root on the phone. Current WIP: the HDD probe returns -1; see
# docs/STATUS.md and kernel patch 0012 for the debug instrumentation.

set -u

if ! lsmod | grep -qE '^wlan[[:space:]]'; then
    modprobe wlan
    echo "modprobe wlan=$?"
fi

echo "=== /dev/wlan ==="
ls -l /dev/wlan 2>&1

echo "=== write ON ==="
printf 'ON' > /dev/wlan
echo "write rc=$?"
sleep 20

echo "=== interfaces ==="
ip -br link
echo "=== modules ==="
lsmod | grep -E '^(wlan|icnss|cfg80211)'
echo "=== recent wlan/icnss dmesg ==="
dmesg | grep -iE "icnss|wlan|qcacld|pld|cnss|hdd|wma|fw_ready|qcwlan" | tail -80
