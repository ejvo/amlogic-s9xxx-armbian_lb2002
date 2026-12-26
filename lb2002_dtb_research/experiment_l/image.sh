#!/bin/bash
# Operate only on a fresh copy of the pinned USB image on the Actions runner.
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd)
bundle=$(realpath "$1")
version=$(basename "$bundle")
k=$version-lb2002can
old=6.18.68-ophub
dtb=meson-g12a-s905l3a-lb2002-experiment-l-v1.dtb
tdma=meson-g12a-s905l3a-e900v22c-uwe5621ds-tdma.dtb
test -f "$2" && test ! -L "$2" || exit 1
loop=$(losetup --find --show --partscan "$2")
root=$(mktemp -d)
boot=$root/boot
cleanup() {
    if mountpoint -q "$boot"; then umount "$boot"; fi
    if mountpoint -q "$root"; then umount "$root"; fi
    losetup -d "$loop"
    rmdir "$root"
}
trap cleanup EXIT
udevadm settle
mount "${loop}p2" "$root"
mount "${loop}p1" "$boot"
test "$(blkid -s UUID -o value "${loop}p2")" = 5740db87-5c50-44f2-958b-8e1963d84baa
cd "$bundle"
test -f "$boot/config-$old"
for name in config initrd.img System.map uInitrd vmlinuz; do
    rm "$boot/$name-$old"
done
tar --no-same-owner --no-same-permissions -xzf "boot-$k.tar.gz" -C "$boot"
cp "$boot/vmlinuz-$k" "$boot/zImage"
cp "$boot/uInitrd-$k" "$boot/uInitrd"
mkdir "$root/usr/src/linux-headers-$k"
tar -xzf "header-$k.tar.gz" -C "$root/usr/src/linux-headers-$k"
tar -xzf "modules-$k.tar.gz" -C "$root/usr/lib/modules"
test -d "$root/usr/lib/modules/$k/kernel"
ln -sfn "/usr/src/linux-headers-$k" "$root/usr/lib/modules/$k/build"
depmod -b "$root" "$k"
grep -F '/uwe5621_bsp_sdio.ko' "$root/usr/lib/modules/$k/modules.dep"
grep -F '/sprdwl_ng.ko' "$root/usr/lib/modules/$k/modules.dep"
# Discard only the old kernel payload on this disposable image.
rm -rf "$root/usr/lib/modules/$old" "$root/usr/src/linux-headers-$old"
tar --no-same-owner --no-same-permissions -xzf "dtb-amlogic-$k.tar.gz" -C "$boot/dtb/amlogic"
cp "$boot/dtb/amlogic/$tdma" "$boot/dtb/amlogic/$dtb"
fdtput -t s "$boot/dtb/amlogic/$dtb" / model 'LB2002 WIFI EXP L'
sed -i "s|^FDT=.*|FDT=/dtb/amlogic/$dtb|" "$boot/uEnv.txt"
sed -i "s|^FDTFILE=.*|FDTFILE='$dtb'|;s|^KERNEL_VERSION=.*|KERNEL_VERSION='$version'|;s|^KERNEL_SIGNATURE=.*|KERNEL_SIGNATURE='lb2002can'|" "$root/etc/ophub-release"
python3 "$src/model.py" "$root/etc/model_database.conf"
install -Dm755 "$src/wifi.sh" "$root/usr/local/sbin/lb2002-wifi"
install -Dm644 "$src/lb2002-wifi.service" "$root/etc/systemd/system/lb2002-wifi.service"
systemctl --root="$root" enable lb2002-wifi.service
sed "s/6.18.68-ophub/$k/g" "$src/test-l.sh" > "$boot/test-l.sh"
plugin=$root/usr/lib/aarch64-linux-gnu/NetworkManager/1.52.1/libnm-device-plugin-wifi.so
test -s "$plugin"
chown root:root "$plugin"
test "$(stat -c %s "$root/usr/lib/firmware/uwe5621ds/wcnmodem.bin")" = 813056
for n in 2 3; do test -s "$root/usr/lib/firmware/uwe5621ds/wifi_56630001_${n}ant.ini"; done
sync
umount "$boot"
umount "$root"
mount -o ro "${loop}p2" "$root"
mount -o ro "${loop}p1" "$boot"
grep -Fx "FDT=/dtb/amlogic/$dtb" "$boot/uEnv.txt"
grep -F 'plymouth.enable=0' "$boot/uEnv.txt"
grep -F "root=UUID=$(blkid -s UUID -o value "${loop}p2") " "$boot/uEnv.txt"
grep -Fx "FDTFILE='$dtb'" "$root/etc/ophub-release"
test "$(fdtget "$boot/dtb/amlogic/$dtb" / model)" = 'LB2002 WIFI EXP L'
test "$(fdtget "$boot/dtb/amlogic/$dtb" /soc/mmc@ffe05000/slot@1/wifi@1 compatible)" = sprd,unisoc-wifi
cmp "$boot/zImage" "$boot/vmlinuz-$k"
cmp "$boot/uInitrd" "$boot/uInitrd-$k"
test "$(stat -c %u:%g "$plugin")" = 0:0
test -x "$root/usr/local/sbin/lb2002-wifi"
test -L "$root/etc/systemd/system/multi-user.target.wants/lb2002-wifi.service"
grep -F "$k" "$boot/test-l.sh"
df -h "$root" "$boot"
