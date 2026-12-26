"""Build from a verified Ophub image. Only the FAT partition is modified."""
import gzip
import hashlib
import shutil
import struct
from pathlib import Path
from tempfile import TemporaryDirectory
from pyfatfs.PyFatFS import PyFatFS

SOURCE = 'https://github.com/ophub/amlogic-s9xxx-armbian/releases/download/Armbian_trixie_arm64_server_2026.12/Armbian_27.02.0_amlogic_s905l3a_trixie_6.18.68_server_2026.12.16.img.gz'
SHA = '87a7fe46880cd588a4bf0e7a4e7a4354c3546b3d875e089df293a37a8c748cdd'
BASE = Path('experiment_l_base.img.gz')
OUT = Path('LB2002-L.img')
TDMA = '/dtb/amlogic/meson-g12a-s905l3a-e900v22c-uwe5621ds-tdma.dtb'
TARGET = '/dtb/amlogic/meson-g12a-s905l3a-lb2002-experiment-l-v1.dtb'


def check(ok, msg):
    if not ok:
        raise ValueError(msg)


def patch(img):
    with img.open('rb') as f:
        mbr = f.read(512)
    start, size = struct.unpack_from('<II', mbr, 454)
    check((start, size) == (8192, 1046528), 'unexpected partition layout')
    offset = start * 512
    with PyFatFS(str(img), offset=offset, read_only=True) as fat:
        orig = fat.readbytes('uEnv.txt')
        dt = fat.readbytes(TDMA)
        check(b'FDT=/dtb/amlogic/meson-g12a-s905l3a-e900v22c.dtb\n' in orig, 'unexpected FDT')
        check(dt.count(b'SKYWORTH E900V22C\0') == 1, 'unexpected DT model')
        for key in (b'sdio_dummy', b'slot@1', b'sprd,unisoc-wifi', b'cap-sdio-irq'):
            check(key in dt, key)
    # Equal length preserves all DT offsets, phandles and padding.
    custom = dt.replace(b'SKYWORTH E900V22C\0', b'LB2002 WIFI EXP L\0')
    env = orig.replace(b'/dtb/amlogic/meson-g12a-s905l3a-e900v22c.dtb', TARGET.encode())
    script = Path(__file__).with_name('test-l.sh').read_bytes().replace(b'\r\n', b'\n')
    files = {'uEnv.orig': orig, TARGET: custom, 'test-l.sh': script, 'uEnv.txt': env}
    with PyFatFS(str(img), offset=offset) as fat:
        for name, data in files.items():
            fat.writebytes(name, data)
    with PyFatFS(str(img), offset=offset, read_only=True) as fat:
        for name, data in files.items():
            check(fat.readbytes(name) == data, name)
        check(fat.readbytes(TDMA) == dt, TDMA)
        print(env.decode())


if __name__ == '__main__':
    with BASE.open('rb') as f:
        check(hashlib.file_digest(f, 'sha256').hexdigest() == SHA, 'source SHA256 mismatch')
    check(not OUT.exists(), 'output already exists')
    with TemporaryDirectory(dir='.') as tmp:
        img = Path(tmp) / OUT.name
        with gzip.open(BASE) as src, img.open('xb') as dst:
            shutil.copyfileobj(src, dst, 2**20)
        patch(img)
        img.rename(OUT)
