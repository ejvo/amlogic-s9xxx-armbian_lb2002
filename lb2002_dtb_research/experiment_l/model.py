"""Add an installer choice while retaining the original E900V22C profile."""
import sys
from pathlib import Path

path = Path(sys.argv[1])
rows = path.read_text().splitlines()
key = "398"
dtb = "meson-g12a-s905l3a-lb2002-experiment-l-v1.dtb"
if any(row.partition(":")[0].strip() == key for row in rows):
    raise SystemExit("installer ID 398 is already assigned")
index, = [i for i, row in enumerate(rows) if row.partition(":")[0].strip() == "304"]
fields = [s.strip() for s in rows[index].split(":")]
if len(fields) != 15 or fields[2] != "s905l3a" or fields[4] != "u-boot-e900v22c.bin":
    raise SystemExit("unexpected s905l3a profile")
fields[0:2] = [key, "LB2002-WHITE-UWE5621DS"]
fields[3] = dtb
fields[7] = "2+32G,100Mb-Nic"
fields[13:] = ["s905l3a-lb2002", "no"]
rows.insert(index + 1, ":".join(fields))
path.write_text("\n".join(rows) + "\n")
