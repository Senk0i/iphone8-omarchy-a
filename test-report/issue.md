## Device

| | |
|---|---|
| Model | iPhone 8 (GSM), `iPhone10,4`, board `apple,d201`, SoC `apple,t8015` (A11) |
| iOS before install | 16.7.x (latest signed at restore, Dec 2026) |
| Orchard (host CLI) | `orchard 0.4.19 (1cc7645e9b2d)`, the same build as in OrchardLinux/tools#355 |
| Orchard release (device) | `0.6.2` (`/etc/orchard/release.json`), kernel package `linux-orchard-apple-16k 0.4.5-1` |
| Omarchy A | `omarchy-version` → `0.6.2` (`/usr/share/omarchy/version` reads `4.6.0-rc1`, upstream commit `e6aec9716dbb8748e0d4e66ff927cb7b04a2e17a`) |
| Kernel | `7.3.0-rc1-orchard-apple-16k #1 SMP PREEMPT 2026-10-22`, aarch64, 16K pages |
| Host | NixOS laptop (nix-ld, usbmuxd, libimobiledevice) |

## Install

`orchard install omarchy-a --split` **completed cleanly: no SEP panic and no `-20` timeout during storage prep.** This contrasts with the earlier D201 report, OrchardLinux/tools#355, where storage prep hit those failures. **Both reports used the same host CLI build (`orchard 0.4.19 (1cc7645e9b2d)`)**, so the difference is unlikely to be the installer version. It's more likely the unit, its iOS version, or storage state. On this unit, the split install went through first time.

## Hardware results

Tested on the device on 2026-12-16, over SSH. The interactive items were checked live while the tester rotated, tapped and plugged in the phone.

| Component | Result | Evidence |
|---|---|---|
| Touch | ✅ Works | `iPhone10,4 Touchscreen` (apple_z2 over SPI). In a live test, 17 taps and swipes registered with correct press/release positions across the whole 750×1334 panel. |
| Wi-Fi | ✅ Works | Connected through NetworkManager on 5 GHz at about -69 dBm, RX 390 / TX 130 Mbit/s. HTTPS through the Wi-Fi interface returns 200. |
| Bluetooth | ✅ Works | `hci0` is powered and unblocked, and a 10 s scan finds nearby devices. Pairing and BT audio were not tested. |
| Speaker audio | ❌ Not working | No ALSA card at all: no `/proc/asound/cards`, `aplay -l` reports no soundcards, no audio driver is bound, and nothing is in the kernel log. The iPhone 8 Plus report #898 (`d21`, same kernel version string) lists the **CS42L75** codec as working, so D201 is probably missing the audio nodes in its device tree or the board config. The shipped `j120-speakers.conf` and `aop-microphone.conf` target iPad boards. |
| Microphone | ❌ Not working | Same cause: no capture device. |
| Vibration (Taptic Engine) | ❌ Not supported | No force-feedback input device (`capabilities/ff` = 0), no vibrator class device, and no haptic driver bound. |
| Backlight | ✅ Works | `max_brightness` 2047. Writes as the user (video group) take effect and restore cleanly. |
| Rotation | ✅ Works | `apple-aop-accel` → `iio-sensor-proxy` → `arch-ipad-rotate-output`. Portrait → `normal`, one landscape → `270`, the other → `90`. About 1–2 s of latency. Once, the transform stayed at `270` for about 3 s after the phone was laid flat before catching up. |
| Sleep / wake | ✅ Works | Power key → `PM: suspend entry (s2idle)` → power key → `suspend exit` after about 272 s. `suspend_stats`: 1 success, 0 fail. |
| Battery level | ✅ Works, ⚠️ gauge jump | `macsmc-battery` reports capacity, voltage, current, health, temperature and cycle count (1184). The pack is about 72 % of design capacity. See the note below. |
| Charging | ✅ Works | On a wall charger, `macsmc-ac/online` goes 0 → 1, status goes Discharging → Charging, and current goes from about -700 mA to about +420–530 mA within seconds. **While connected to the laptop's USB port only (USB gadget `configured`), it did not charge: about -600 mA, `ac online=0`.** Likely the host port's current limit, but worth noting. |

**Battery gauge recalculated when the charger connected:** the reported level jumped **78 % → 57 %**. The full-capacity estimate (`energy_full`) dropped **4.98 Wh → 3.87 Wh**, and `energy_now` went from 3.68 to 2.12 Wh. The cell didn't drain; the gauge re-estimated on plug-in, possibly because this is an aged pack (1184 cycles).

## Software issues (existing omarchy-a issues, confirmed here)

- **OrchardLinux/omarchy-a#403**: Agents → Add → Claude stops with "Couldn't add the Claude account – Installing the Claude CLI didn't finish". `omarchy-a` 0.6.2-1 still doesn't depend on `mise-bin` (2026.12.9-1 is in `[omarchy]` but not installed). A second cause, added there: the desktop's PATH is fixed at `/usr/local/bin:/usr/bin` by `arch-ipad-login-session`, so even a natively installed `claude` in `~/.local/bin` (which works on the 16K kernel) isn't found by the panel.
- **OrchardLinux/omarchy-a#255**: no `sftp-server`, so `scp`/`sftp` fail. Here the cause is that dropbear's compiled-in subsystem path `/usr/libexec/sftp-server` doesn't exist, and `openssh` isn't installed. The workaround (`openssh` + a symlink) is confirmed with `scp` from the host; details are in a comment there.

## Still untested

Cameras, cellular modem, Touch ID, GPS, proximity / ambient light, Bluetooth audio and pairing, and USB host mode.
