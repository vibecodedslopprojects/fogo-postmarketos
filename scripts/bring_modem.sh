#!/bin/sh
# Bring up the fogo modem safely after boot.
#
# mmi_annotate/mmi_info must be loaded before the modem starts, and a
# process must hold /dev/subsys_modem open to keep the subsystem online.
# Run as root on the phone (e.g. via sudo sh bring_modem.sh).

set -u

modprobe mmi_annotate
echo "mmi_annotate=$?"
modprobe mmi_info
echo "mmi_info=$?"
lsmod | grep -i mmi

cat > /tmp/modem_hold.sh <<'INNER'
#!/bin/sh
exec 3</dev/subsys_modem 2>/tmp/modem_open.err || {
    echo "open failed" > /tmp/modem_hold.status
    exit 1
}
echo "opened $(date)" > /tmp/modem_hold.status
while :; do sleep 3600; done
INNER
chmod +x /tmp/modem_hold.sh

if [ ! -e /tmp/modem_hold.status ]; then
    setsid /tmp/modem_hold.sh >/dev/null 2>&1 &
fi
sleep 12

echo "=== status ==="
cat /tmp/modem_hold.status 2>&1
cat /tmp/modem_open.err 2>&1
echo "=== subsystems ==="
for d in /sys/bus/msm_subsys/devices/subsys*; do
    echo "$(cat "$d/name") $(cat "$d/state")"
done
echo "=== tqftpserv ==="
ls -la /var/log/tqftpserv.log 2>&1
tail -20 /var/log/tqftpserv.log 2>&1
echo "=== recent dmesg ==="
dmesg | grep -iE "icnss|wlfw|msa|qmi|subsys|modem" | tail -40
