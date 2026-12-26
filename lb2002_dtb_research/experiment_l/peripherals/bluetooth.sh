#!/bin/bash
set -euo pipefail
dir=/run/lb2002-bt
fw=/lib/firmware/uwe5621ds
test -d /sys/module/uwe5621_bsp_sdio
modprobe hci_uart
modprobe sprdbt_tty
for attempt in {1..20}; do
    for radio in /sys/devices/platform/mtty/rfkill/rfkill*; do
        if [[ -c /dev/ttyBT0 && -r "$radio/type" && $(cat "$radio/type") == bluetooth ]]; then
            break 2
        fi
    done
    sleep .5
done
test -c /dev/ttyBT0
test "$(cat "$radio/type")" = bluetooth
# Stable, locally administered address distinct from Wi-Fi. Never bake one into the image.
python3 - <<'PY'
from pathlib import Path
addr = bytearray.fromhex(Path('/sys/class/net/wlan0/address').read_text().strip().replace(':',''))
if len(addr) != 6 or not any(addr) or addr[0] & 1:
    raise SystemExit("No usable WLAN address")
addr[0] |= 2
addr[-1] ^= 1
Path('/run/lb2002-bt/addr').write_text(addr.hex(':').upper()+'\n')
PY
ln -sfn "$fw/bt_configure_pskey.ini" "$dir/pskey.ini"
ln -sfn "$fw/bt_configure_rf_marlin3e_3.ini" "$dir/rf.ini"
test -s "$dir/pskey.ini" && test -s "$dir/rf.ini" || exit 1
echo 0 > "$radio/soft"
test "$(cat "$radio/soft")" = 0
exec /usr/local/libexec/lb2002/hciattach -n -s 1500000 /dev/ttyBT0 sprd
