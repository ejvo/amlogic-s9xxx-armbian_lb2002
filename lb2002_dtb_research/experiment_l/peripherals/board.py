"""Patch a copy of the exact Ophub TDMA DTB. Never hard-code phandles."""
from pathlib import Path
import subprocess as sp
import sys

dt = Path(sys.argv[1])


def get(node, prop, kind='s'):
    return sp.check_output(['fdtget', '-t', kind, dt, node, prop], text=True).strip()


def put(node, prop, *values, kind='s'):
    sp.run(['fdtput', '-t', kind, dt, node, prop, *map(str, values)], check=True)


def check(ok, msg):
    if not ok:
        raise SystemExit(msg)


def symbol(name):
    return get('/__symbols__', name)


def handle(name):
    return get(symbol(name), 'phandle', 'u')


ao = handle('gpio_ao')
spdif = symbol('spdifout_a')
h4 = handle('spdif_out_h_pins')
check(get(spdif, 'pinctrl-0', 'u') == handle('spdif_ao_out_pins'), 'Unexpected S/PDIF mux')
check(get(symbol('ir'), 'status') == 'okay', 'IR disabled')
leds = sp.check_output(['fdtget', '-l', dt, '/leds'], text=True).split()
pins = {led: get('/leds/'+led, 'gpios', 'u') for led in leds}
for name, pin in [('net_led', 9), ('remote_led', 10), ('power_led', 11)]:
    check(pins[name] == f'{ao} {pin} 1', f'Unexpected LED {name}')
check(get('/audio-amplifier-0', 'enable-gpios', 'u') == f'{ao} 2 0', 'Unexpected audio GPIO')
compat = get('/', 'compatible').split()
check('amlogic,g12a' in compat, 'Not G12A')
put('/', 'compatible', 'ejvo,lb2002-white', *compat)
put(spdif, 'pinctrl-0', h4, kind='u')
# The AO bank on this LB2002 has no usable IRQ for GPIOAO_3.
keys = '/lb2002-keys'
button = keys + '/button-reset'
sp.run(['fdtput', '-c', dt, keys, button], check=True)
put(keys, 'compatible', 'gpio-keys-polled')
put(keys, 'poll-interval', 20, kind='u')
put(button, 'label', 'factory_reset')
put(button, 'gpios', ao, 3, 1, kind='u')
put(button, 'linux,code', 408, kind='u')  # KEY_RESTART, input event only
put(button, 'debounce-interval', 60, kind='u')
put('/', 'model', 'LB2002 WIFI EXP L')
check(get(spdif, 'pinctrl-0', 'u') == h4, 'S/PDIF routing')
check(get(button, 'gpios', 'u') == f'{ao} 3 1', 'Reset GPIO')
check(get(button, 'linux,code', 'u') == '408', 'Reset code')
