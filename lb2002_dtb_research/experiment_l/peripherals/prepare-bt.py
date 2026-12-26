"""Adapt pinned Armbian hciattach_opi for the LB2002 SDIO controller."""
import hashlib
from pathlib import Path
import sys

data = Path(sys.argv[1]).read_bytes()
if hashlib.sha256(data).hexdigest() != 'd0dbdabbadd181155a151c1f8e9aba19c3727e6243e841216f238b9bacf9111d':
    raise SystemExit('Unknown hciattach_opi binary')
# Redirect the board address and both configuration paths, preserving ELF offsets.
for old, new in [
    (b'/sys/class/addr_mgt/addr_bt', b'/run/lb2002-bt/addr'),
    (b'/lib/firmware/bt_configure_pskey.ini', b'/run/lb2002-bt/pskey.ini'),
    (b'/lib/firmware/bt_configure_rf.ini', b'/run/lb2002-bt/rf.ini'),
]:
    if len(new) > len(old) or data.count(old + b'\0') != 1:
        raise SystemExit('Unexpected path layout')
    data = data.replace(old + b'\0', new.ljust(len(old)+1, b'\0'))
Path(sys.argv[2]).write_bytes(data)
