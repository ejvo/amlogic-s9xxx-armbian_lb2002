#!/usr/bin/python3
"""Bring up only the controller attached to the onboard ttyBT0."""
import errno
import fcntl
from pathlib import Path
import socket
import time

for _ in range(60):
    for dev in Path('/sys/class/bluetooth').glob('hci[0-9]*'):
        if dev.resolve().parent.name != 'ttyBT0':
            continue
        for switch in dev.glob('rfkill*/soft'):
            switch.write_text('0\n')
        index = int(dev.name[3:])
        with socket.socket(socket.AF_BLUETOOTH, socket.SOCK_RAW, socket.BTPROTO_HCI) as sock:
            try:
                fcntl.ioctl(sock, 0x400448C9, index)  # HCIDEVUP on arm64
            except OSError as exc:
                if exc.errno == errno.EBUSY:
                    continue
                if exc.errno != errno.EALREADY:
                    raise
        print(f'{dev.name} on ttyBT0 powered')
        raise SystemExit(0)
    time.sleep(.5)
raise SystemExit('No ready controller on ttyBT0')
