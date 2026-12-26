#!/bin/bash
set -euo pipefail
cd "$1"
version=$(basename "$PWD")
[[ $version =~ ^6\.18\.[0-9]+$ ]]
k=$version-lb2002can
sha256sum -c sha256sums
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for part in boot modules header dtb-amlogic; do
    test -s "$part-$k.tar.gz"
done
tar -xzf "boot-$k.tar.gz" -C "$tmp"
for name in config vmlinuz uInitrd initrd.img System.map; do test -s "$tmp/$name-$k"; done
for option in CAN_GS_USB=m CAN_SLCAN=m CAN_MCP251X=m CAN_MCP251XFD=m AML_WIFI_DEVICE_UWE5621=y WLAN_UWE5622=m; do
    grep -Fx "CONFIG_$option" "$tmp/config-$k"
done
tar -tf "modules-$k.tar.gz" > "$tmp/modules"
for mod in uwe5621_bsp_sdio sprdwl_ng gs_usb slcan mcp251x mcp251xfd; do
    grep -E "/$mod\.ko(\.(xz|gz|zst))?$" "$tmp/modules"
done
tar -xzf "dtb-amlogic-$k.tar.gz" -C "$tmp"
dt="$tmp/meson-g12a-s905l3a-e900v22c-uwe5621ds-tdma.dtb"
test "$(fdtget "$dt" /soc/mmc@ffe05000/slot@1/wifi@1 compatible)" = sprd,unisoc-wifi
test "$(fdtget "$dt" /wifi32k clock-frequency)" = 32768
read -r gpio line polarity < <(fdtget -t u "$dt" /sdio-pwrseq reset-gpios)
test "$line:$polarity" = 71:1
fdtget "$dt" /soc/mmc@ffe05000/slot@1 cap-sdio-irq
