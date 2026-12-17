# iphone8-omarchy-a

Linux on an iPhone 8: [Omarchy A](https://github.com/OrchardLinux/omarchy-a)
(Arch Linux ARM, touch-first desktop) with a comic-book **halftone rice**,
plus the runbook and `bootstrap.sh` to put it all back after a reinstall.

<p align="center">
<img src="docs/screenshots/city.png" width="190" alt="City page">
<img src="docs/screenshots/comic.png" width="190" alt="Comic page">
<img src="docs/screenshots/main.png" width="190" alt="Main page">
<img src="docs/screenshots/apps.png" width="190" alt="All apps">
</p>
<p align="center">
<img src="docs/screenshots/terminal.png" width="190" alt="Terminal">
<img src="docs/screenshots/keyboard.png" width="190" alt="On-screen keyboard">
<img src="docs/screenshots/lock.png" width="190" alt="Lock screen">
</p>

<p align="center"><sub>Swipe left: City → Comic → Main → Sec → all apps.</sub></p>

**Inspiration:** the design is based on the Omarchy home screen by
[@simonschubert](https://x.com/simonschubert), rebuilt for the iPhone 8.
All art is redrawn by scripts in `rice/art/`.

## Contents

- [The rice](#the-rice) · [Horizontal home screen](#horizontal-home-screen)
- Recovery: [hardware](#hardware) · [install](#3-install-omarchy-a) ·
  [cold boot](#4-cold-boot-after-power-off-or-a-dead-battery) ·
  [SSH](#5-ssh-in) · [restore](#6-restore-this-setup)
- [Known issues](#known-issues-and-workarounds) · [Repo layout](#repo-layout) · [License](#license)

## The rice

Charcoal paper, cream ink, one muted red, comic-panel halftone. An Omarchy
shell plugin (QML), a matching theme, wallpapers, terminal, keyboard and lock
screen. Tuned for a 2 GB A11 phone: animations cap their frame rate, rest
when idle and stop off screen. Only user-level extension points are used;
nothing under `/usr` is changed.

**Weather location** is a local setting, not part of the repo: copy
`config/weather.example.json` to `config/weather.json` (gitignored) or to
`~/.config/halftone/weather.json` and set your place, latitude and longitude.
`bootstrap.sh` installs it.

By default the pages sit on the home screen's Today card, flipped vertically.
Switched on, the **horizontal home screen** makes them the home screen
itself, swiped sideways (see below). The pages:

- **Main:** date and weather (Open-Meteo, cached 30 min, for the place in
  `~/.config/halftone/weather.json`), a fastfetch-style
  system card, a pixel koi pond, what's new in Claude Code (the newest
  release with real changes, from Claude Code's own cached changelog; no
  network), Claude usage (Omarchy's own collector, run when the card shows
  and every 5 min while it does: 5-hour, weekly, a Mythos meter that fills
  once Anthropic reports a Mythos limit for the account, and pace), launch
  tiles and a prompt bar.
- **Comic:** two halftone panels (pool, palms and a neon SENK0I sign),
  now-playing for any MPRIS player, a watchlist (SCHD VOO NVDA AAPL TSM from
  Yahoo's chart endpoint, hourly; tap a row to feature it, remembered), and
  a cat on a window sill watching a far city under hairline twinkling stars.
- **City:** a skyline that follows the local weather: clear by day (sun) or
  night (moon and stars), cloudy, storm or fog art, with rain or snow by
  intensity (a light rain sprinkles, a heavy one pours), wind streaks
  (breezy, windy, gusty), rain leaning with the wind and lightning in a
  storm; a clock box and a weather tag ("LIGHT RAIN"); agent tiles, a
  halftone eye, a compact system card and Hacker News' top 4 (tap opens
  Firefox; cached 30 min). Panels are ruled with slanted gutters, like a
  comic page. To preview a weather, write e.g.
  `{"weather_code":65,"wind_gusts_10m":45}` to
  `~/.local/state/halftone/weather-test`; delete it to go back.
- **Sec:** radios (and whether any can do monitor mode: the built-in
  brcmfmac cannot; a **CAPTURE** button appears when an interface that can
  shows up), nearby Wi-Fi from NetworkManager (scanned when the page opens;
  open and WEP networks in red), the LAN (`ip neigh`; **SWEEP** pings the
  /24, or runs `nmap -sn` when installed; private MACs tagged `rand`), the
  newest captures in `~/caps` (tap one to run aircrack-ng with a list from
  `~/caps/wordlists`) and tiles for aircrack, nmap, tcpdump and `~/caps`
  that open foot with a cheat sheet (`sec-tool.sh`). Addresses, MACs and
  BSSIDs stay dotted until tapped (10 s). Tools:
  `sudo pacman -S --needed aircrack-ng nmap tcpdump`.

  > **Authorized testing only:** only test networks you own or have
  > written permission to test.

  <p align="center"><img src="docs/screenshots/sec.png" width="190" alt="Sec page"></p>
  <p align="center"><sub>Sec page; networks and addresses pixelated with
  <code>scripts/redact.py</code>.</sub></p>
- **Control center:** the net panel (Wi-Fi signal, tap-to-reveal IP, SSH
  sessions, last login, listening ports) sits in the empty space under the
  tiles. With the horizontal home screen it shows once the center is open
  and stays until it closes (it can't see the center's pages or a drag),
  and an **Omarchy** tile (the Omarchy menu) sits on the unused Night tile.
  Both are an overlay: Omarchy's control center has no slot for plugins.

### Horizontal home screen

Swipe left from **City** to **Comic**, **Main**, then a page of **every
app** with the dock under it. City is the home page: Home comes back to it.
On City the top bar is empty, so the skyline runs edge to edge up to the
top of the screen; on the other pages the bar comes back on a clear
background (`halftone-homescreen/bar.sh` edits only the bar part of
`shell.json`, when a page settles across that line; `homescreen.sh off` puts
the bar back exactly as it was). A clear bar needs
`omarchy-bar-text-color`, which Omarchy A doesn't ship: the repo adds a
small one in `~/.local/bin` (the `path` dotfiles). `scripts/topbar.sh
hide|show|status` empties or restores the bar by hand.
The halftone pages pause behind the lock screen (the plugin asks
`omarchy-shell lock status`; if that ever fails, it pauses after 30 s
without a touch), with an app in front and with the screen off.

It is `managed/.config/omarchy/plugins/halftone-homescreen`, a modified
copy of Omarchy A's home screen that replaces Omarchy's own while it is on.
Only `~/.config/omarchy-ipad/shell.json` changes; nothing under `/usr`.

```bash
~/iphone8-omarchy-a/scripts/homescreen.sh on      # switch to it (restarts the shell; unlock once)
~/iphone8-omarchy-a/scripts/homescreen.sh off     # back to Omarchy's home and the vertical card
~/iphone8-omarchy-a/scripts/homescreen.sh status
```

**Rollback**, from SSH too, even with the shell dead or the screen blank:
`~/iphone8-omarchy-a/scripts/homescreen.sh off`. It backs up shell.json to
`~/.local/state/iphone8-bootstrap/homescreen/` first and restarts only the
shell, never labwc. Run only that; restarting labwc repeatedly ends the
login loop after three quick crashes.

After changing the plugins' files under a running shell, restart the shell
(or log out and in) before `on`: the shell keeps QML files it has already
loaded, and the clone would get the old pager (empty pages).

Over SSH, `omarchy-shell omarchy.home launch <desktop-id>` starts an app as a
tap does, and `omarchy-shell omarchy.home dockMove <desktop-id> <place>`
moves a dock icon as a drag does.

Not there yet (Omarchy gives third-party plugins a narrower API than its
own home screen): pull-down search, the long-press app menu, double-tap for
the wallpaper picker, and Omarchy's hidden-app list.

Also themed: foot (from the theme), fastfetch (a phone-sized layout with a
halftone logo), starship, the on-screen keyboard's colors, notifications and
the lock screen (`themes/halftone/shell.toml`), four wallpapers, and icons
for the apps Omarchy's set lacks. Only user-level extension points are used:
a plugin, a theme, an icon set, stow-linked dotfiles.

**Battery and CPU.** Anything that moves runs at a capped frame rate, rests
after a while, and stops when the card isn't on screen (another page, an app
in front, the lock screen, the screen off). Each frame redraws the whole
screen, about 1.9 % CPU per frame per second on the A11. Measured idle CPU
of the shell, untouched:

| Page | Moving | Then | Resting |
|---|---|---|---|
| Main (koi) | 11–13 % at 6 fps, 45 s (now 8 fps, faster fish: about 15 %, estimated, not yet measured) | 4 % at 2 fps | 0.6 % |
| Comic (stars) | 2.8–3.4 % at 2 fps, 45 s | about 1 % (a twinkle every 2 s) | 0.1–0.3 % |
| City (rain, snow or wind) | about 7.3 % at 4 fps, 45 s | | 0.2–0.7 % (frozen mid-fall) |
| City (clear, calm) | nothing moves | | 0.2–0.7 % |

A tap wakes an animation. To redraw the art: `cd rice/art && python3
comic.py` (or `city.py`, `koi.py`, `wallpaper.py`, `wallpapers.py`).

## Hardware

| | |
|---|---|
| Phone | iPhone 8 (GSM), `iPhone10,4`, board D201, A11 (`t8015`), 2 GB RAM |
| iOS before install | 16.7.x (latest signed at restore, Dec 2026) |
| Orchard (host CLI) | `orchard 0.4.19 (1cc7645e9b2d)` |
| Orchard release on the phone | 0.6.2, kernel package `linux-orchard-apple-16k 0.4.5-1` |
| OS | Omarchy A 0.6.2 (Arch Linux ARM), kernel `7.3.0-rc1-orchard-apple-16k` (16K pages), labwc + foot, user `tablet` |

## 1. Prepare the phone

- **Restore iOS 16.7.x and don't set a passcode afterwards.** palera1n on
  A11 with iOS 16 needs a phone that has had **no passcode since its last
  restore**. Removing a passcode later isn't enough; restore again.
- Charge it, and use a known-good Lightning cable.

## 2. Prepare the host (NixOS laptop, fish shell)

In `configuration.nix`, then `sudo nixos-rebuild switch`:

```nix
programs.nix-ld.enable = true;     # orchard ships prebuilt binaries
services.usbmuxd.enable = true;    # USB connection to the phone
environment.systemPackages = with pkgs; [ libimobiledevice ];
```

## 3. Install Omarchy A

From the laptop (works as-is in fish):

```fish
curl -fsSL https://github.com/OrchardLinux/omarchy-a/releases/latest/download/install.sh | sh
orchard install omarchy-a --split
```

The split install on this unit completed with no SEP panic and no `-20`
storage-prep timeout (compare OrchardLinux/tools#355, same CLI build).

## 4. Cold boot (after power-off or a dead battery)

Linux isn't on the phone's normal boot path: each cold boot goes through DFU.

1. Plug the phone into the laptop.
2. Enter **DFU mode** (iPhone 8): press and release **Volume Up**, press and
   release **Volume Down**, then hold **Side** until the screen goes black.
   Keep holding Side and also hold **Volume Down** for 5 s, then let go of
   Side but keep holding Volume Down for another 5–10 s. The screen stays
   black in DFU; if an Apple logo appears, start again.
3. On the laptop: `orchard launch`

A reboot from Linux goes back to iOS; to get Linux again, repeat the DFU
steps and `orchard launch`.

### If the screen freezes or goes black (session still running)

Seen after a GPU fault (see known issues). Over SSH:

```bash
omarchy-restart-shell          # restarts the shell; often enough
# still black? restart the compositor (closes open apps, back at the lock screen):
export $(tr '\0' '\n' < /proc/$(pgrep -x quickshell)/environ | grep -E '^(LABWC_PID|WAYLAND_DISPLAY|XDG_RUNTIME_DIR)='); labwc --exit
```

Check `journalctl -k | grep -i 'gpu'` for `GPU MMU fault` lines first.

## 5. SSH in

The installer imports the laptop's key; the Orchard key lives on the laptop
in `~/.cache/orchard/private/ssh/`.

```fish
ssh -i ~/.cache/orchard/private/ssh/<key> tablet@<phone address>
```

The phone is reachable over USB networking and, once Wi-Fi is set up, on the
LAN. The SSH server is dropbear (`orchard-ssh.service`, keys only).

## 6. Restore this setup

On the phone, after Wi-Fi is up:

```bash
sudo pacman -Sy --needed git github-cli     # git may already be there
gh auth login                               # GitHub.com, HTTPS, device code
gh repo clone Senk0i/iphone8-omarchy-a ~/iphone8-omarchy-a
cd ~/iphone8-omarchy-a
./bootstrap.sh --dry-run                    # optional: see what would change
./bootstrap.sh
```

Then log out and back in (or reboot) so the desktop session picks up the
new PATH.

`bootstrap.sh` is safe to re-run. It:

1. installs the packages in `packages/pacman.txt` (+ `foreign.txt` via yay)
   that are missing. It syncs the databases only on a fresh install and
   **doesn't do a full upgrade**, which is left to you;
2. links `/usr/libexec/sftp-server` → `/usr/lib/ssh/sftp-server` so
   scp/SFTP work (see known issues);
3. links `dotfiles/` into `$HOME` with GNU stow (`--no-folding`: files, not
   directories);
4. copies `managed/` into `$HOME` (files Omarchy rewrites; see below);
5. puts `~/.local/bin` on PATH for the shell (`~/.bashrc`), the desktop
   (`~/.config/labwc/environment`) and user services
   (`~/.config/environment.d/`);
6. sets the theme from `managed/theme.name`;
7. installs Claude Code with the native installer if it's missing;
8. installs `scripts/secret-scan.sh` as the repo's pre-commit hook.

Anything it replaces is copied first to
`~/.local/state/iphone8-bootstrap/backup-<time>/`.

Not restored on purpose: logins and keys (`gh`, Claude, SSH), Wi-Fi
passwords, browser profiles. Log in again by hand.

## Saving changes

```bash
cd ~/iphone8-omarchy-a
./capture.sh                # copy live configs, package lists, test report in
git add -A
git diff --cached | grep -inE 'key|token|password|secret'   # review any hit
git commit -m "..."         # the pre-commit hook scans again
git push
```

### Why two kinds of dotfiles

| Folder | How it's installed | What goes there |
|---|---|---|
| `dotfiles/<package>/` | GNU stow symlinks | Files Omarchy never rewrites: bash, labwc, fastfetch (config + logo), starship, fontconfig, qtengine, Omarchy hooks/branding, PATH, desktop entries. |
| `managed/` | copied | Files Omarchy **replaces** when it saves them (`shell.json` via `jq … && mv`, `foot.ini` via `sed -i`, Qt app configs, web-app launchers), which would turn a symlink into a plain file: home screen/dock/bar (`.config/omarchy-ipad/shell.json`), foot, folio, omactivity, mimeapps, the YouTube web app, theme name. |
| `managed/` folders | copied whole | Omarchy refuses symlinks in a plugin folder, and copies a theme elsewhere: the `halftone-home` plugin (all three pages), the `halftone` theme (palette, `shell.toml`, wallpapers), the papercraft icon additions. |

The list lives in `scripts/files.sh`. On this device, the shell reads
`~/.config/omarchy-ipad/shell.json`, not upstream Omarchy's
`~/.config/omarchy/shell.json`.

## Known issues and workarounds

From the test report in `test-report/` (filed upstream):

| Issue | Workaround |
|---|---|
| **No audio** (speaker and mic): no sound card on D201, while the iPhone 8 Plus (`d21`, #898) has its CS42L75 codec working. | None yet; probably missing from D201's device tree or board config. |
| **No vibration**: no haptic driver. | None. |
| **Desktop "add Claude account" fails** ("Installing the Claude CLI didn't finish"): it installs CLIs with `mise`, but `omarchy-a` doesn't depend on `mise-bin` (it is in `[omarchy]`, just not installed), and the desktop's PATH lacks `~/.local/bin` (OrchardLinux/omarchy-a#403). | Install Claude Code with the native installer and add `~/.local/bin` to the desktop PATH. `bootstrap.sh` does both. (`sudo pacman -S mise-bin` fixes only the install step.) |
| **scp/SFTP fail**: dropbear expects `/usr/libexec/sftp-server`, which doesn't exist; no `scp` (OrchardLinux/omarchy-a#255). | `pacman -S openssh` + `ln -sf /usr/lib/ssh/sftp-server /usr/libexec/sftp-server` (in `bootstrap.sh`; confirmed working). |
| **Doesn't charge from the laptop's USB port** (stays at about -600 mA). | Use a wall charger: about +420–530 mA. |
| **Battery % jumps when the charger connects** (78 % → 57 % seen; the full-capacity estimate went 4.98 → 3.87 Wh). The gauge re-estimates; the pack is at 1184 cycles, about 72 % of design. | Cosmetic; read the level after a few minutes on charge. |
| Rotation lags 1–2 s, once about 3 s. | Lock rotation (`omarchy-rotation-lock on`) if it gets in the way. |
| **GPU faults black out the session**: VS Code (Electron) and, in testing, large mipmapped images moved every frame in QML caused kernel `GPU MMU fault` + resets; the screen stayed black or stuck. | VS Code runs without the GPU (`~/.vscode/argv.json`, `~/.config/code-flags.conf`); the rice moves only plain shapes and small sprites. Recovery steps above. |
| **No native Spotify or YouTube app for ARM Linux**: Spotify's client is x86-only, and `spotify-player`'s built-in app ID is refused by Spotify ("redirect_uri: Not matching configuration"). | YouTube as an Omarchy web app (in the app library). Spotify would need your own Spotify developer app ID. |

## Repo layout

```
bootstrap.sh          restore (idempotent)
config/               local settings: weather.example.json (your weather.json is gitignored)
capture.sh            live config → repo
scripts/files.sh      what is backed up, and how
scripts/secret-scan.sh  pre-commit secret check
scripts/redact.py       pixelates regions of a screenshot before it goes in the repo
scripts/homescreen.sh   horizontal home screen on/off/status (the rollback)
scripts/topbar.sh       top bar hide/show/status (shell.json's bar part)
dotfiles/             stow packages, mirrored by path under $HOME
managed/              copied configs + theme.name; the plugin, theme, icons
  .config/omarchy/plugins/halftone-home/   the Today card (QML + data scripts)
  .config/omarchy/plugins/halftone-homescreen/  horizontal home screen (Omarchy A's, modified; MIT, see its NOTICE)
rice/art/             scripts that draw every image (python3, no deps)
rice/perf.sh          CPU/battery sampler for the card
docs/screenshots/     the images above (grim, on the phone)
packages/             pacman -Qqen / -Qqem
test-report/          the upstream test report and issues
```

## License

MIT (see `LICENSE`), for the scripts, QML and configs in this repo.

`managed/.config/omarchy/plugins/halftone-homescreen/` is a modified copy of
Omarchy A's home screen (`desktop/shell/shell/plugins/home` in
[OrchardLinux/omarchy-a](https://github.com/OrchardLinux/omarchy-a)), MIT,
Copyright (c) David Heinemeier Hansson: its own `LICENSE` and `NOTICE` (what
changed) are in that folder.

The look and layout are based on a design by
[@simonschubert](https://x.com/simonschubert); Omarchy,
Omarchy A and Orchard are separate projects under their own licenses.
