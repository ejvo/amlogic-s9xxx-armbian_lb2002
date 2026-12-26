# Armbian for LB2002 · Amlogic S905L3A

[Русский](README.md) · [Download v1.1](https://github.com/ejvo/amlogic-s9xxx-armbian_lb2002/actions/runs/51963658154/artifacts/17918490736) · [Upstream documentation](README.upstream.md)

A **Debian 13 Trixie ARM64 server image** for the white LB2002 with a UWE5621DS wireless module. The board profile targets 2 GB RAM, 32 GB eMMC and 100 Mbps Ethernet. The image boots from USB and provides a command-line system. Install applications separately.

Check the board revision and wireless module before flashing. Other S905L3A boxes may use different GPIO assignments, storage or bootloaders.

## Download and boot

1. Sign in to GitHub and open [build 51963658154](https://github.com/ejvo/amlogic-s9xxx-armbian_lb2002/actions/runs/51963658154). Download the ZIP under **Artifacts**. If it has expired, check [image builds](https://github.com/ejvo/amlogic-s9xxx-armbian_lb2002/actions/workflows/lb2002-image.yml) or rebuild below. The [kernel archives](https://github.com/ejvo/amlogic-s9xxx-armbian_lb2002/releases/tag/kernel_lb2002) are build inputs.
2. Extract the ZIP. Verify the compressed image with `sha256sum -c *.img.gz.sha256` or compare `Get-FileHash .\*.img.gz -Algorithm SHA256` in PowerShell with the supplied checksum.
3. Write the image to a spare USB drive using a gzip-aware imaging tool, or decompress it first. **Writing the image erases the selected drive.** Avoid attaching multiple copies with identical UUIDs.
4. Boot from USB using the boot method supported by your bootloader. Use a 115200 baud UART console. If prompted to transfer setup from tty1, answer `y` and create your credentials.
5. Check the board and storage as root. Expect `LB2002 WIFI EXP L` and `6.18.x-lb2002can`.

```sh
uname -r
tr -d '\0' </proc/device-tree/model
echo
findmnt /
findmnt /boot
lsblk -o NAME,SIZE,TRAN,MOUNTPOINTS
systemctl --failed
nmcli device status
nmcli device wifi list ifname wlan0 --rescan yes
nmcli --ask device wifi connect "SSID" ifname wlan0
ip -4 addr show wlan0
```

Replace `SSID` with your network name. If the interface is missing, check `journalctl -b -u lb2002-wifi` and `sh /boot/test-l.sh`.

## Hardware status

Tests cover one board with kernel `6.18.71-lb2002can`.

| Component | Status |
| --- | --- |
| USB and eMMC | USB boot, installation and subsequent eMMC boots tested. |
| Wi-Fi | 2.4 and 5 GHz scans, NetworkManager connection, DHCP and automatic reconnection tested. |
| Ethernet | Fast Ethernet profile on `eth0`. Throughput unmeasured. |
| IR and LEDs | DD22 remote tested. Ten Android keymaps supply 386 NEC/NECX codes. Power, LAN link and IR feedback indicators configured. |
| Reset | Mapped to `KEY_RESTART`. No factory reset handler is installed. |
| HDMI and ALSA | HDMI video tested on a TV. U200 audio routing configured. Analog and S/PDIF signals require physical verification. |
| Bluetooth | UWE5621DS initialization, kernel fix and BlueZ included. Reliable pairing remains unconfirmed. |
| USB-CAN | Kernel includes `gs_usb` and `slcan`. Use the included `can-utils` to verify your adapter and bus. |

## Optional eMMC installation

**This overwrites internal storage.** Back up the original system and prepare a recovery method first. Verify cold USB boot, the root filesystem location, networking and console access. Stop if storage errors occur.

Run `armbian-install` as root. Select **398 — LB2002-WHITE-UWE5621DS**. If this profile is missing, check the image version before proceeding. After installation, shut down, remove USB storage, power on and verify the root device using `findmnt /` and `lsblk`.

## Rebuild

Run [LB2002 L — 1 Compile kernel 6.18](https://github.com/ejvo/amlogic-s9xxx-armbian_lb2002/actions/workflows/lb2002-kernel.yml). Copy the complete **LB2002 image input** filename from the successful run summary. Paste it into `kernel_asset` in [LB2002 L — 2 Build Trixie image](https://github.com/ejvo/amlogic-s9xxx-armbian_lb2002/actions/workflows/lb2002-image.yml). An empty input selects the latest matching 6.18 bundle. Download the image and checksum under **Artifacts**. The kernel patch version may change as 6.18.y advances.

[Board notes in Russian](lb2002_dtb_research/experiment_l/README.md) · [Upstream project](https://github.com/ophub/amlogic-s9xxx-armbian) · [License](LICENSE)
