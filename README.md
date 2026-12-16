# iphone8-omarchy-a

Backup and recovery runbook for Omarchy A on an iPhone 8. If the phone dies
or gets reinstalled: install Omarchy A (below), clone this repo on the phone,
run `./bootstrap.sh`, log out and back in.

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
| `dotfiles/<package>/` | GNU stow symlinks | Files Omarchy never rewrites: bash, labwc, fastfetch, starship, fontconfig, qtengine, Omarchy hooks/branding, PATH, desktop entries, and later the rice's plugins, themes and backgrounds. |
| `managed/` | copied | Files Omarchy **replaces** when it saves them (`shell.json` via `jq … && mv`, `foot.ini` via `sed -i`, Qt app configs), which would turn a symlink into a plain file: home screen/dock/bar (`.config/omarchy-ipad/shell.json`), foot, folio, omactivity, mimeapps, theme name. |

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

## Repo layout

```
bootstrap.sh          restore (idempotent)
capture.sh            live config → repo
scripts/files.sh      what is backed up, and how
scripts/secret-scan.sh  pre-commit secret check
dotfiles/             stow packages, mirrored by path under $HOME
managed/              copied configs + theme.name
packages/             pacman -Qqen / -Qqem
test-report/          the upstream test report and issues
```
