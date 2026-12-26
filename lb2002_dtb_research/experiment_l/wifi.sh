#!/bin/bash
set -eu
host=ffe05000.mmc:slot@1
for i in {1..30}; do
    for card in /sys/bus/sdio/devices/*:1; do
        case "$(readlink -f "$card")" in
            */"$host"/*:1) break 2 ;;
        esac
    done
    if (( i == 30 )); then echo "Missing SDIO function 1 on $host" >&2; exit 1; fi
    sleep 1
done
modprobe uwe5621_bsp_sdio sdio_host="$host" irq_type=1
modprobe sprdwl_ng
for i in {1..30}; do
    if [[ -d /sys/class/net/wlan0 ]]; then exit 0; fi
    sleep 1
done
echo "wlan0 did not appear" >&2
exit 1
