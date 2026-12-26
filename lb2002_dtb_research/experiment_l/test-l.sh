#!/bin/sh
set -eu
host=ffe05000.mmc:slot@1
dt=/proc/device-tree
slot=$dt/soc/mmc@ffe05000/slot@1
model=$(tr -d '\000' < "$dt/model")
echo "Model=$model kernel=$(uname -r)"
cat /proc/cmdline
fail() { echo "L FAIL $*" >&2; exit 1; }
[ "$model" = "LB2002 WIFI EXP L" ] || fail "wrong live DTB"
[ "$(uname -r)" = 6.18.68-ophub ] || fail "unexpected kernel"
[ "$(id -u)" = 0 ] || fail "run as root"
[ -f "$slot/cap-sdio-irq" ] && [ -d "$slot/wifi@1" ] || fail "missing TDMA slot"
trap 'ls -l /sys/bus/sdio/devices/; ip -br link; dmesg | grep -Ei "ffe05000|sdio|sprd|uwe56|wcn|marlin|wifi|firmware" | tail -100' EXIT
n=0
while :; do
    for dev in /sys/bus/sdio/devices/*; do
        case "$(readlink -f "$dev")" in
            */"$host"/*:1) echo "SDIO $dev on $host"; break 2 ;;
        esac
    done
    n=$((n+1))
    [ "$n" -lt 20 ] || fail "no SDIO function 1 on $host"
    sleep 1
done
[ -s /lib/firmware/uwe5621ds/wcnmodem.bin ] || fail "missing firmware"
if [ ! -d /sys/module/uwe5621_bsp_sdio ]; then
    modprobe uwe5621_bsp_sdio sdio_host="$host" irq_type=1
fi
params=/sys/module/uwe5621_bsp_sdio/parameters
for p in sdio_host irq_type; do
    if [ -r "$params/$p" ]; then echo "$p=$(cat "$params/$p")"; fi
done
modprobe sprdwl_ng
n=0
while [ ! -d /sys/class/net/wlan0 ]; do
    n=$((n+1))
    [ "$n" -lt 30 ] || fail "wlan0 timeout"
    sleep 1
done
ip link set wlan0 up
iw dev wlan0 link
scan=$(mktemp)
trap 'rm -f "$scan"; exit 1' HUP INT TERM
if timeout 35 iw dev wlan0 scan > "$scan" || { sleep 4 && timeout 35 iw dev wlan0 scan > "$scan"; }; then
    count=$(grep -c '^BSS ' "$scan" || true)
    rm -f "$scan"
    echo "L SCAN BSS=$count"
    [ "$count" -gt 0 ] || fail "empty scan"
else
    rm -f "$scan"
    fail "scan failed or busy"
fi
