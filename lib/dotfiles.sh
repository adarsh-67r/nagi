# shellcheck shell=bash
# Shared by install.sh (your home) and iso/profile (the live user's home). Run from the repo root.

WALLPAPER_DIR=Pictures/wallpaper

# copy_dotfiles <folder> <home>: put the dotfiles and wallpapers into <folder>, with the paths in them written for <home>.
copy_dotfiles() {
  local to=$1 home=$2 theme_dir f rel
  while IFS= read -r f; do
    rel=${f#dotfiles/*/}
    mkdir -p "$to/$(dirname "$rel")"
    cp -a "$f" "$to/$rel"
    if grep -qIF __HOME__ "$to/$rel"; then sed -i "s|__HOME__|$home|g" "$to/$rel"; fi
  done < <(find dotfiles -type f)
  # COSMIC's background config points at the theme bundle's own copy of the wallpaper.
  theme_dir=$to/.local/share/cosmic/com.system76.CosmicThemeBundle.nagi.wallpapers
  mkdir -p "$to/$WALLPAPER_DIR" "$theme_dir"
  cp -r wallpapers/. "$to/$WALLPAPER_DIR"/
  cp wallpapers/giyu.jpeg "$theme_dir"/
}
