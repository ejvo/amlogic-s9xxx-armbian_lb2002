"""Run after logging in as root on the serial console and closing the terminal."""
import re
import sys
import time
from pathlib import Path
import serial


def run(port="COM15"):
    log = Path(time.strftime("experiment_l_%Y%m%d_%H%M%S.log"))
    with serial.Serial(port, 115200, timeout=0.25) as tty, log.open("xb") as out:
        print(log)
        tty.reset_input_buffer()

        def wait(pattern, seconds):
            deadline = time.monotonic() + seconds
            buf = b""
            while time.monotonic() < deadline:
                chunk = tty.read(tty.in_waiting or 1)
                if chunk:
                    out.write(chunk)
                    out.flush()
                    buf += chunk
                    match = re.search(pattern, buf)
                    if match:
                        return match
            raise SystemExit("Timeout. Check serial log and root prompt.")

        tty.write(b"\r")
        wait(rb"root@[^\r\n#]+#\s*", 5)
        tty.write(b"sh /boot/test-l.sh; printf '\\nL_RESULT=%s\\n' $?\r")
        return int(wait(rb"L_RESULT=(\d+)\r?\n", 210)[1])


if __name__ == "__main__":
    try:
        sys.exit(run(*sys.argv[1:]))
    except serial.SerialException as error:
        sys.exit(str(error))
