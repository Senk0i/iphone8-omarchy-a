<!-- Title: Desktop "add Claude account" fails: mise isn't installed, and ~/.local/bin is only on PATH via ~/.bashrc -->

## Summary

On the desktop, adding a Claude account fails with:

> Couldn't add the Claude account – Installing the Claude CLI didn't finish

Two things cause it:

1. `omarchy-agent-account-add` installs missing agent CLIs with `mise`, but **`mise` isn't installed** on the image and isn't in any configured pacman repo, so the install fails immediately.
2. After a manual install, the desktop **still can't find `claude`**, because `~/.local/bin` is only added to `PATH` in `~/.bashrc`. So it falls back to `mise` again and fails the same way.

## Environment

- iPhone 8 (GSM, D201, `iPhone10,4`), Omarchy A `0.6.2` (`/usr/share/omarchy/version`: `4.6.0-rc1`)
- Kernel `7.3.0-rc1-orchard-apple-16k` (16K pages)
- Hardware report: OrchardLinux/orchard#`<N>`

## Details

`omarchy-agent-account-add`, at `cli_missing` and the block after it:

```bash
if cli_missing; then
  ...
  install_cli env MISE_MINIMUM_RELEASE_AGE=0 mise install "$package"   # or: mise use -g
  ...
fi || fail "$(omarchy-i18n agents.installCliFailed "$name")"
```

```
$ command -v mise          # (nothing)
$ pacman -Si mise          # error: package 'mise' was not found
```

**The manual native install of Claude Code works on the 16K-page kernel.** It puts `claude` at `~/.local/bin/claude`, which links into `~/.local/share/claude/versions/`. But the only place that adds `~/.local/bin` to `PATH` is `~/.bashrc`:

```
$ env -i HOME=$HOME sh -c 'command -v claude'      # not found
$ env -i HOME=$HOME bash -c 'command -v claude'    # not found
$ systemctl --user show-environment | grep ^PATH   # no PATH set
```

`cli_missing()` searches the desktop session's `PATH`, which never read `~/.bashrc`. So it reports the CLI as missing and tries `mise` again.

## Suggested fix

- Ship `mise`, or fall back to the vendor's native installer when `mise` isn't available.
- Put `~/.local/bin` on `PATH` for the whole session, not only interactive bash: for example `/etc/profile.d/` plus `~/.config/environment.d/` (or a system `environment.d` entry) so the systemd user manager and labwc see it.
- Optionally, have `cli_missing()` also check `~/.local/bin/<provider>` directly.
