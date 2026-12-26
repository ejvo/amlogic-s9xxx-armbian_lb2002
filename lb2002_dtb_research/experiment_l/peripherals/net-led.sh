#!/bin/bash
set -eu
export LC_ALL=C
led=/sys/class/leds/net_led
# sprdwl_ng can report carrier=1 while disconnected. Check the actual association.
previous=
while :; do
    value=0
    if read -r carrier 2>/dev/null < /sys/class/net/eth0/carrier && [[ $carrier == 1 ]]; then
        value=1
    elif [[ -d /sys/class/net/wlan0 ]] && iw dev wlan0 link 2>/dev/null | grep -q '^Connected to '; then
        value=1
    fi
    if [[ "$previous" != "$value" && -e "$led/brightness" ]]; then
        echo none > "$led/trigger"
        echo "$value" > "$led/brightness"
        previous=$value
    fi
    sleep 2
done
