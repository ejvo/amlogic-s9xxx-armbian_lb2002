"""Run on the Actions host before packaging or against a mounted rootfs."""
from pathlib import Path
import sys
import tomllib

base = Path(__file__).resolve().parent
keymap = tomllib.loads((base/'lb2002.toml').read_text())['protocols'][0]
assert keymap['protocol'] == 'nec'
keys = {int(code, 16): key for code, key in keymap['scancodes'].items()}
counts = {}
for code in keys:
    address = code >> 8
    counts[address] = counts.get(address, 0) + 1
assert counts == {4:50, 1:53, 0x2bd:17, 0x411:26, 0x1fd:53,
                  0x22:38, 0xb3:38, 0xb2:38, 0x3b:35, 0:38}, counts
assert len(keys) == 386
assert [keys[n] for n in (0x22ca, 0x22d2, 0x2299, 0x22c1, 0x22ce, 0x228d,
                          0x229c, 0x2280, 0x2281)] == [
    'KEY_UP', 'KEY_DOWN', 'KEY_LEFT', 'KEY_RIGHT', 'KEY_OK', 'KEY_EDIT',
    'KEY_MUTE', 'KEY_VOLUMEUP', 'KEY_VOLUMEDOWN']
if len(sys.argv) > 1:
    root = Path(sys.argv[1])
    for unit in base.glob('*.service'):
        assert (root/'etc/systemd/system'/unit.name).read_bytes() == unit.read_bytes()
        for line in unit.read_text().splitlines():
            if line.startswith('ExecStart='):
                exe = root / line.split('=', 1)[1].lstrip('/')
                assert exe.is_file() and exe.stat().st_mode & 0o111, exe
    for cmd in ['candump', 'cansend', 'amixer', 'aplay', 'ir-keytable',
                'bluetoothctl', 'rfkill', 'iw', 'alsactl']:
        assert any((root / directory / cmd).is_file()
                   for directory in ['usr/bin', 'usr/sbin']), cmd
print('LB2002 peripheral checks passed')
