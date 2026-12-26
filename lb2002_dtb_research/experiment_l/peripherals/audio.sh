#!/bin/bash
set -euo pipefail
for i in {1..30}; do
    if amixer -c U200 scontrols >/dev/null 2>&1; then break; fi
    sleep 1
done
# PCM0 -> TDM B -> HDMI and line out. PCM1 -> S/PDIF A.
set_control() { amixer -q -c U200 cset "name=$1" "$2"; }
set_control 'FRDDR_A SINK 1 SEL' 'OUT 1'
set_control 'FRDDR_A SRC 1 EN Switch' on
set_control 'TDMOUT_B SRC SEL' 'IN 0'
set_control 'TOHDMITX I2S SRC' 'I2S B'
set_control 'TOHDMITX Switch' on
set_control 'TOACODEC SRC' 'I2S B'
set_control 'TOACODEC OUT EN Switch' on
set_control 'FRDDR_B SINK 1 SEL' 'OUT 3'
set_control 'FRDDR_B SRC 1 EN Switch' on
set_control 'SPDIFOUT_A SRC SEL' 'IN 1'
# Only seed volume once. Keep user mute and volume on later boots.
state=/var/lib/lb2002
if [[ ! -e $state/audio-initialized ]]; then
    amixer -q -c U200 sset ACODEC -- -24dB unmute
    mkdir -p "$state"
    alsactl store U200
    touch "$state/audio-initialized"
fi
