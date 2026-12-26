#!/bin/bash
set -euo pipefail
for i in {1..30}; do
    for rc in /sys/class/rc/rc[0-9]*; do
        if [[ -r "$rc/uevent" ]] && grep -qx 'DRV_NAME=meson-ir' "$rc/uevent"; then
            modprobe ir_nec_decoder
            exec ir-keytable -s "${rc##*/}" -c -w /etc/rc_keymaps/lb2002.toml -p nec
        fi
    done
    sleep 1
done
echo 'meson-ir not registered' >&2
exit 1
