#!/bin/bash
# Called only for the mounted, disposable Trixie rootfs on a native ARM64 runner.
set -Eeuo pipefail
trap 'echo "::error file=lb2002_dtb_research/experiment_l/peripherals/packages.sh,line=$LINENO::$BASH_COMMAND failed ($?)"' ERR
root=$1
mountpoint -q "$root"
[[ $(uname -m) == aarch64 && $(chroot "$root" dpkg --print-architecture) == arm64 ]]
# Ophub replaces the distribution kernel outside dpkg. Record its existing
# metadata warnings before installing packages and reject any new issues.
audit_packages() {
    chroot "$root" /usr/bin/env LC_ALL=C dpkg --audit
}
before=$(audit_packages)
printf 'Initial dpkg audit:\n%s\n' "$before"
scratch=$(mktemp -d)
policy=$root/usr/sbin/policy-rc.d
dns=$root/etc/resolv.conf
sources=$root/tmp/lb2002.list
save() {
    if [[ -e "$1" || -L "$1" ]]; then mv "$1" "$scratch/$2"; fi
}
restore() {
    rm -f "$1"
    if [[ -e "$scratch/$2" || -L "$scratch/$2" ]]; then mv "$scratch/$2" "$1"; fi
}
cleanup() {
    if mountpoint -q "$root/proc"; then umount "$root/proc"; fi
    if mountpoint -q "$root/dev"; then umount "$root/dev"; fi
    restore "$policy" policy
    restore "$dns" dns
    rm -f "$sources"
    rmdir "$scratch"
}
save "$policy" policy
save "$dns" dns
trap cleanup EXIT
printf '#!/bin/sh\nexit 101\n' > "$policy"
chmod 755 "$policy"
cp -L /etc/resolv.conf "$dns"
mount --bind /dev "$root/dev"
mount -t proc proc "$root/proc"
echo 'deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] https://deb.debian.org/debian trixie main' > "$sources"
apt_in_image() {
    chroot "$root" /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C DEBIAN_FRONTEND=noninteractive \
        apt-get -o Dpkg::Use-Pty=0 -o Dir::Etc::sourcelist=/tmp/lb2002.list -o Dir::Etc::sourceparts=- \
        -o Acquire::Retries=4 -o Acquire::Languages=none -o APT::Update::Error-Mode=any "$@"
}
apt_in_image update
packages=(ir-keytable can-utils alsa-utils bluez rfkill iw)
apt_in_image install --no-install-recommends --no-upgrade -y "${packages[@]}"
apt_in_image clean
after=$(audit_packages)
if [[ -n "$after" && "$after" != "$before" ]]; then
    diff -u <(printf '%s\n' "$before") <(printf '%s\n' "$after") >&2 || true
    exit 1
fi
for package in "${packages[@]}"; do
    status=$(chroot "$root" dpkg-query -W -f='${db:Status-Status}' "$package")
    [[ $status == installed ]]
done
apt_in_image check
chroot "$root" sh -ec 'for cmd in ir-keytable candump cansend amixer aplay bluetoothctl rfkill; do command -v "$cmd"; done'
