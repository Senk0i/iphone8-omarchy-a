# What the repo backs up, relative to $HOME. Sourced by capture.sh and
# bootstrap.sh. Two kinds, because Omarchy rewrites some files by replacing
# them (jq > tmp && mv, sed -i, Qt's atomic save), which would turn a stow
# symlink back into a plain file and silently fork it from the repo.

# STOWED: linked from dotfiles/<package>/<path> with GNU stow. Omarchy never
# rewrites these. Format: "<stow package> <path under $HOME>".
STOWED=(
  "bash .bashrc"
  "bash .bash_profile"
  "bash .bash_logout"
  "labwc .config/labwc/rc.xml"
  "labwc .config/labwc/autostart"
  "fastfetch .config/fastfetch/config.jsonc"
  "fastfetch .config/fastfetch/halftone.txt"
  "starship .config/starship.toml"
  "fontconfig .config/fontconfig/fonts.conf"
  "qtengine .config/qtengine/config.json"
  "omarchy .config/omarchy/branding/about.txt"
  "omarchy .config/omarchy/branding/about-compact.txt"
  "omarchy .config/omarchy/hooks/theme-set.d/omafox"
  "path .config/environment.d/10-local-bin.conf"
  "path .local/bin/omarchy-bar-text-color"  # a clear top bar needs it (Omarchy A lacks it)
  "applications .local/share/applications/foot.desktop"
)

# MANAGED: copied into place by bootstrap.sh and copied back by capture.sh.
MANAGED=(
  ".config/omarchy-ipad/shell.json"    # home screen, dock, bar (omarchy-shell-config: mv)
  ".config/foot/foot.ini"              # omarchy-display-text-size: sed -i
  ".config/folio/folio.conf"           # Qt settings (atomic save)
  ".config/omactivity/omactivity.conf" # Qt settings (atomic save)
  ".config/mimeapps.list"              # xdg-mime / omarchy-default-*
  ".local/share/applications/YouTube.desktop"  # omarchy-webapp-install writes it
  ".config/code-flags.conf"  # VS Code off the GPU (it faults the A11)
)

# MANAGED_DIRS: whole folders copied in and out, never linked. Omarchy
# refuses symlinks inside a plugin folder (omarchy-plugin-validate; the
# registry's scan skips them), and omarchy-theme-set copies a theme into
# ~/.local/state/omarchy/current, where stow's relative links would break.
MANAGED_DIRS=(
  ".config/omarchy/plugins/halftone-home"   # the Today card (QML)
  ".config/omarchy/plugins/halftone-homescreen"  # horizontal home screen (off unless scripts/homescreen.sh on)
  ".config/omarchy/themes/halftone"         # palette + wallpaper
  ".config/omarchy/icons/papercraft"        # icons drawn for apps the set lacks
)

THEME_STATE=".local/state/omarchy/current/theme.name"
