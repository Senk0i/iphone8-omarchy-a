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
  "starship .config/starship.toml"
  "fontconfig .config/fontconfig/fonts.conf"
  "qtengine .config/qtengine/config.json"
  "omarchy .config/omarchy/branding/about.txt"
  "omarchy .config/omarchy/branding/about-compact.txt"
  "omarchy .config/omarchy/hooks/theme-set.d/omafox"
  "path .config/environment.d/10-local-bin.conf"
  "applications .local/share/applications/foot.desktop"
)

# MANAGED: copied into place by bootstrap.sh and copied back by capture.sh.
MANAGED=(
  ".config/omarchy-ipad/shell.json"    # home screen, dock, bar (omarchy-shell-config: mv)
  ".config/foot/foot.ini"              # omarchy-display-text-size: sed -i
  ".config/folio/folio.conf"           # Qt settings (atomic save)
  ".config/omactivity/omactivity.conf" # Qt settings (atomic save)
  ".config/mimeapps.list"              # xdg-mime / omarchy-default-*
)

# Whole directories stowed as-is (Job 2's user plugins, themes and
# backgrounds go here once they exist). Format: "<stow package> <dir>".
STOWED_DIRS=(
  "omarchy-plugins .config/omarchy/plugins"
  "omarchy-themes .config/omarchy/themes"
  "omarchy-backgrounds .config/omarchy/backgrounds"
)

THEME_STATE=".local/state/omarchy/current/theme.name"
