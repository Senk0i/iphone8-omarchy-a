Same failure for **Claude** on an **iPhone 8 (GSM, D201)** with Omarchy A 0.6.2 (`omarchy-a` 0.6.2-1, kernel package `linux-orchard-apple-16k` 0.4.5-1). Agents → Add → Claude stops with:

> Couldn't add the Claude account – Installing the Claude CLI didn't finish

`omarchy-a` 0.6.2-1 still doesn't depend on `mise-bin`. `mise-bin` 2026.12.9-1 is available in `[omarchy]` but isn't installed. Hardware report: OrchardLinux/orchard#928

**A second problem, which shows up once the CLI is installed another way.** Claude Code's native installer works on the 16K-page kernel and puts `claude` in `~/.local/bin`. But the panel still doesn't see it:

- `arch-ipad-login-session` sets the desktop's `PATH=/usr/local/bin:/usr/bin` before starting labwc. Before the workaround below, the running labwc, quickshell and foot all had exactly that PATH.
- `~/.local/bin` is only added in `~/.bashrc`, which the desktop never reads.
- So `cli_missing()` doesn't find `claude` on the session PATH, decides it's missing, and goes back to `mise`.

Shipping `mise-bin` should fix the install step (per the original report; not tested here). A CLI installed any other way (vendor installer, `~/.local/bin`) stays invisible to the panel and to everything else started from the desktop.

**Workaround, confirmed** (Claude CLI installed with the native installer, without `mise-bin`):

1. Create `~/.config/labwc/environment` with an absolute path, because the session's PATH is fixed:
   ```
   PATH=/home/<user>/.local/bin:/usr/local/bin:/usr/bin
   ```
2. Power → Log out. That runs `labwc --exit`, and `arch-ipad-login-session` starts labwc again in the same login, with no reboot.

After logging back in, the shell started by labwc (quickshell) has `PATH=/home/<user>/.local/bin:/usr/local/bin:/usr/bin`. **Agents → Add → Claude then works: it finds the native `claude` and goes through without trying `mise`.**

Suggested, in addition to depending on `mise-bin`:

- include `$HOME/.local/bin` in the PATH `arch-ipad-login-session` exports (and in `environment.d` for user services), and/or
- have `cli_missing()` also check `$HOME/.local/bin/<provider>`.
