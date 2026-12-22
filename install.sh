#!/usr/bin/env bash
# nagi (凪): Arch Linux + COSMIC setup.
#   ./install.sh        restore everything on a fresh archinstall system (run as your user, not root);
#                       a menu picks the optional groups below
#   ./install.sh --all  same, with every optional group and no menu
#   ./install.sh save   copy this machine's setup into the repo
#   ./install.sh update apply the repo to an installed system (new packages, configs, scripts); nagi-update pulls first
set -euo pipefail
cd "$(dirname "$0")"
source lib/ui.sh
source lib/editor-theme.sh

# Dotfiles, relative to $HOME, saved under dotfiles/<group>/. Never add anything holding tokens/keys.
SHELL_FILES=(.zshrc .config/zsh/nagi.zsh .config/zsh/fzf.zsh .config/starship.toml .config/fastfetch .config/bat .config/eza
  .config/yazi .config/lazygit/config.yml)
# Desktop-wide: Qt on Wayland, font rendering. GTK theming is COSMIC's own.
DESKTOP_FILES=(.config/environment.d/95-qt.conf .config/fontconfig)
# COSMIC: theme, panel/dock, compositor, shortcuts, fonts, terminal.
COSMIC_FILES=(.config/cosmic/com.system76.CosmicTk .config/cosmic/com.system76.CosmicTerm
  .config/cosmic/com.system76.CosmicTheme.Dark .config/cosmic/com.system76.CosmicTheme.Dark.Builder .config/cosmic/com.system76.CosmicTheme.Mode
  .config/cosmic/com.system76.CosmicThemeBundle.nagi.Background .config/cosmic/com.system76.CosmicThemeBundle.nagi.Builder
  .config/cosmic/com.system76.CosmicThemeBundle.nagi.Package .config/cosmic/com.system76.CosmicThemeBundle.nagi.Theme
  .config/cosmic/com.system76.CosmicBackground .config/cosmic/com.system76.CosmicBackground.Dark
  .config/cosmic/com.system76.CosmicComp .config/cosmic/com.system76.CosmicWorkspaces .config/cosmic/com.system76.CosmicIdle
  .config/cosmic/com.system76.CosmicPanel .config/cosmic/com.system76.CosmicPanel.Panel .config/cosmic/com.system76.CosmicPanel.Dock
  .config/cosmic/com.system76.CosmicPanelButton .config/cosmic/com.system76.CosmicAppList .config/cosmic/com.system76.CosmicAppLibrary
  .config/cosmic/com.system76.CosmicAppletTime .config/cosmic/com.system76.CosmicAppletBattery .config/cosmic/com.system76.CosmicAppletAudio
  .config/cosmic/com.system76.CosmicSettings.Shortcuts .config/cosmic/com.system76.CosmicSettings.WindowRules)
APP_FILES=(.config/btop .config/htop .config/mimeapps.list .config/spotify-flags.conf .npmrc
  .config/chromium-flags.conf .config/brave-flags.conf .config/brave-origin-flags.conf .config/helium-browser-flags.conf
  .config/wireplumber/wireplumber.conf.d/51-nagi-bluetooth.conf .config/zed/themes
  .config/opencode/themes .config/micro/colorschemes/nagi.micro .config/micro/colorschemes/nagi-asa.micro
  .config/nvim)
WALLPAPER_DIR=Pictures/wallpaper
# Generic /etc files.
ETC_FILES=(snapper/configs/root systemd/zram-generator.conf)
# HP OMEN 16 (board 8BCD) only, in hardware/omen-8bcd/: lets the RTX 4050 sleep and resume.
OMEN_ETC_FILES=(modprobe.d/nvidia-s0ix.conf)
OMEN_BOARD=8BCD

# Gaming packages are kept out of the saved lists.
SKIP='^(lib32-)?(wine.*|steam|protonplus|gallium-nine.*|mangohud|mangoverlay|gamemode|game-devices-udev)$'
# GPU drivers are picked per machine by chwd, not copied from mine.
GPU='^(lib32-)?(nvidia.*|opencl-nvidia.*|libva-nvidia-driver|egl-wayland|vulkan-radeon|vulkan-intel|intel-media-driver|xf86-video-.*|linux-.*-nvidia.*)$'

# App catalog (packages/apps.txt). Catalog packages are pulled out of the saved lists and only installed when picked.
mapfile -t APPS < <(grep -v '^#' packages/apps.txt)
declare -A KERNELS=(
  ["CachyOS + LTS"]="linux-cachyos linux-cachyos-headers linux-cachyos-lts linux-cachyos-lts-headers"
  ["CachyOS"]="linux-cachyos linux-cachyos-headers"
  ["Stock"]=""
)
# Menu choices. Empty kernel/warp (as in `update`) means: install none of the optional packages.
declare -A CFG=([kernel]="" [parallel]=5 [warp]="")
PICKED=()  # app labels

SERVICES=(NetworkManager bluetooth cosmic-greeter power-profiles-daemon systemd-timesyncd
  limine-snapper-sync snapper-cleanup.timer docker.socket warp-svc
  nvidia-suspend nvidia-resume nvidia-hibernate nvidia-powerd)

# archinstall boots from its own limine.conf; hand booting to limine-mkinitcpio-hook so every kernel
# and every snapper snapshot gets a menu entry. The kernel command line is taken from the running boot.
setup_limine() {
  if ! grep -q '^KERNEL_CMDLINE' /etc/default/limine 2>/dev/null; then
    local cmd; cmd=$(sed -E 's/(^| )(BOOT_IMAGE|initrd)=[^ ]*//g' /proc/cmdline)
    sudo tee /etc/default/limine >/dev/null <<EOT
ESP_PATH="$(bootctl --print-esp-path 2>/dev/null || echo /boot)"
KERNEL_CMDLINE[default]+="$cmd quiet loglevel=3"
BOOT_ORDER="*, *lts, *fallback, Snapshots"
TARGET_OS_NAME="Arch Linux"
EOT
  fi
  sudo mkinitcpio -P
  sudo limine-update
}

is_omen() { [[ "$(cat /sys/class/dmi/id/board_name 2>/dev/null)" == "$OMEN_BOARD" ]]; }

copy_group() {  # copy_group <group> <files...>
  local g=$1 f; shift
  for f in "$@"; do
    [[ -e ~/$f ]] || { echo "not on this machine, kept nagi's copy: ~/$f"; continue; }
    rm -rf "dotfiles/$g/$f"; mkdir -p "dotfiles/$g/$(dirname "$f")"; cp -a ~/"$f" "dotfiles/$g/$f"
  done
}

save() {
  # Only on a clean repo, so `git restore .` always undoes a save.
  [[ -z $(git status --porcelain) ]] || { echo "Uncommitted changes in nagi. Commit them first, then save."; exit 1; }
  # wallpapers/ is curated in the repo (size variants live only there), so it isn't saved from this machine.
  copy_group shell "${SHELL_FILES[@]}"
  local f
  copy_group desktop "${DESKTOP_FILES[@]}"
  copy_group apps "${APP_FILES[@]}"
  copy_group cosmic "${COSMIC_FILES[@]}"
  # Store home paths as a placeholder so the configs work for any username.
  grep -rlIF "$HOME" dotfiles | xargs -r sed -i "s|$HOME|__HOME__|g" || true  # grep exits 1 when nothing matches
  for f in "${ETC_FILES[@]}"; do [[ -e /etc/$f ]] || continue; mkdir -p "system/$(dirname "$f")"; cp /etc/"$f" "system/$f"; done
  for f in "${OMEN_ETC_FILES[@]}"; do [[ -e /etc/$f ]] || continue; mkdir -p "hardware/omen-8bcd/etc/$(dirname "$f")"; cp /etc/"$f" "hardware/omen-8bcd/etc/$f"; done
  # Package lists are edited by hand: one machine's packages aren't what everyone should get.
  local new
  new=$(pacman -Qqe | grep -v -- '-debug$' | grep -Ev "$SKIP" | grep -Ev "$GPU" | grep -vxFf packages/pacman.txt | grep -vxFf packages/aur.txt || true)
  [[ -z $new ]] || printf 'Installed here but not in packages/ (add by hand if nagi should ship them):\n%s\n' "$new"
  echo "Saved. Review with: git diff   Undo with: git restore . && git clean -fd dotfiles"
}

pacman_tweaks() {
  local o
  for o in Color ILoveCandy VerbosePkgLists DisableDownloadTimeout; do
    grep -q "^$o" /etc/pacman.conf || sudo sed -i "/^\[options\]/a $o" /etc/pacman.conf
  done
  sudo sed -i "s/^#\?ParallelDownloads.*/ParallelDownloads = ${CFG[parallel]}/" /etc/pacman.conf
  # Build AUR packages on all cores.
  sudo sed -i "s/^#\?MAKEFLAGS=.*/MAKEFLAGS=\"-j$(nproc)\"/" /etc/makepkg.conf
}

add_repos() {
  if ! grep -q '^\[chaotic-aur\]' /etc/pacman.conf; then
    # Keyservers are flaky; try several.
    local ks
    for ks in keyserver.ubuntu.com keys.openpgp.org pgp.mit.edu; do
      timeout 30 sudo pacman-key --recv-key 3056513887B78AEB --keyserver $ks && break
    done
    sudo pacman-key --lsign-key 3056513887B78AEB
    sudo pacman -U --noconfirm 'https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-keyring.pkg.tar.zst' \
      'https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-mirrorlist.pkg.tar.zst'
    printf '\n[chaotic-aur]\nInclude = /etc/pacman.d/chaotic-mirrorlist\n' | sudo tee -a /etc/pacman.conf >/dev/null
  fi
  if ! grep -q '^\[cachyos\]' /etc/pacman.conf; then
    local tmp; tmp=$(mktemp -d)
    curl -fsSL https://mirror.cachyos.org/cachyos-repo.tar.xz | tar -xJ -C "$tmp"
    # shellcheck disable=SC2024  # the redirects are the terminal on purpose, not files sudo should own
    (cd "$tmp/cachyos-repo" && sudo ./cachyos-repo.sh </dev/tty >/dev/tty 2>&1)
    rm -rf "$tmp"
  fi
  sudo sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf
  sudo pacman -Syu --noconfirm
}

# GPU drivers the CachyOS way: chwd detects the hardware and installs the matching profile.
gpu_drivers() {
  sudo pacman -S --needed --noconfirm chwd
  sudo chwd -a
}

in_lists() { grep -qxF "$1" packages/pacman.txt packages/aur.txt; }
is_picked() { printf '%s\n' "${PICKED[@]}" | grep -qxF "$1"; }

# Menu starts from this machine's setup, as recorded by the last `save`.
menu_defaults() {
  local e cat label pkgs
  PICKED=()
  for e in "${APPS[@]}"; do
    IFS='|' read -r cat label pkgs <<<"$e"
    if in_lists "${pkgs%% *}"; then PICKED+=("$label"); fi
  done
  CFG[kernel]=Stock
  if in_lists linux-cachyos; then CFG[kernel]=CachyOS; fi
  if in_lists linux-cachyos-lts; then CFG[kernel]="CachyOS + LTS"; fi
  CFG[warp]=no
  if in_lists cloudflare-warp-bin; then CFG[warp]=yes; fi
}



pick_apps() {
  local cats cat e c label pkgs sel ticked items keep=()
  # An array, not a `while read` loop: gum would eat the loop's stdin.
  mapfile -t cats < <(printf '%s\n' "${APPS[@]}" | cut -d'|' -f1 | awk '!seen[$0]++')
  for cat in "${cats[@]}"; do
    items=() ticked=()
    for e in "${APPS[@]}"; do
      IFS='|' read -r c label pkgs <<<"$e"
      [[ $c == "$cat" ]] || continue
      items+=("$label")
      if is_picked "$label"; then ticked+=("$label"); fi
    done
    center_choose "── ${cat} ──  (x toggles, enter saves, esc skips)" "${items[@]/#/[x] }"
    # Esc keeps this category as it was.
    sel=$(gum choose --no-limit --height 10 --header "── ${cat} ──  (x toggles, enter saves, esc skips)" \
      --selected "$(IFS=,; echo "${ticked[*]}")" --selected-prefix "[x] " --unselected-prefix "[ ] " "${items[@]}") || sel=$(printf '%s\n' "${ticked[@]}")
    keep=()
    for label in "${PICKED[@]}"; do printf '%s\n' "${items[@]}" | grep -qxF "$label" || keep+=("$label"); done
    PICKED=("${keep[@]}")
    while IFS= read -r label; do [[ -n $label ]] && PICKED+=("$label"); done <<<"$sel"
  done
}

pick_one() {  # pick_one <key> <header> <options...>
  local key=$1 header=$2 sel; shift 2
  center_choose "$header" "$@"
  sel=$(gum choose --header "$header" --selected "${CFG[$key]}" "$@") || return 0
  CFG[$key]=$sel
}

summary() {
  local apps; apps=$(printf '%s, ' "${PICKED[@]}"); apps=${apps%, }
  # --width makes gum wrap inside the box; wider than the terminal, the border breaks.
  gum style --border rounded --border-foreground "#88b5f0" --foreground "#d5e7ff" --padding "1 2" \
    --width "$(( $(tput cols) - 4 ))" \
    "Apps       ${apps:-none}" "Kernel     ${CFG[kernel]}" "Graphics   chwd auto-detect" \
    "Downloads  ${CFG[parallel]} at a time" "WARP       ${CFG[warp]}"
}

# Xero-style main menu: each row shows its value and opens its own picker. --all skips it with the defaults.
main_menu() {
  menu_defaults
  [[ ${1:-} == --all ]] && return
  command -v gum >/dev/null || sudo pacman -S --needed --noconfirm gum >/dev/null
  ui_colors
  local sel rows last=""
  while true; do
    clear
    banner
    rows=("1. Apps                │ ${#PICKED[@]} selected"
      "2. Kernel              │ ${CFG[kernel]}"
      "3. Parallel downloads  │ ${CFG[parallel]}"
      "4. Cloudflare WARP     │ ${CFG[warp]}"
      "──────────────────────────────────────"
      "5. Start installation"
      "0. Exit")
    center_choose "Set up your install. The desktop itself is always installed." "${rows[@]}"
    # Reopen on the row just used; its text changes with the value, so match by number.
    sel=$(gum choose --height 12 --header "Set up your install. The desktop itself is always installed." \
      --selected "$(printf '%s\n' "${rows[@]}" | grep -m1 "^${last:-1}\. ")" "${rows[@]}") || exit 0
    last=${sel%%.*}
    case $last in
      1) pick_apps ;;
      2) pick_one kernel "Kernel (Stock = the one archinstall set up)" "CachyOS + LTS" "CachyOS" "Stock" ;;
      3) pick_one parallel "pacman parallel downloads" 3 5 8 10 15 ;;
      4) pick_one warp "Cloudflare WARP (VPN client)" yes no ;;
      5) clear; summary; gum confirm "Install nagi with this setup?" && return ;;
      0) exit 0 ;;
    esac
  done
}

# Package list for this install: saved lists minus every optional package, plus the picked ones.
# Package lists are space-separated names (no globs), split into words on purpose.
# shellcheck disable=SC2206
packages_for_install() {
  local e cat label pkgs optional=() picked=()
  for e in "${APPS[@]}"; do
    IFS='|' read -r cat label pkgs <<<"$e"
    optional+=($pkgs)
    if is_picked "$label"; then picked+=($pkgs); fi
  done
  optional+=(${KERNELS["CachyOS + LTS"]} cloudflare-warp-bin)
  if [[ -n ${CFG[kernel]} ]]; then picked+=(${KERNELS[${CFG[kernel]}]}); fi
  if [[ ${CFG[warp]} == yes ]]; then picked+=(cloudflare-warp-bin); fi
  cat packages/pacman.txt packages/aur.txt | grep -vxF -f <(printf '%s\n' "${optional[@]}")
  printf '%s\n' "${picked[@]}" | grep . || true
}

# archinstall mounts a separate @.snapshots subvolume on /.snapshots, which makes
# `snapper create-config` fail. Arch wiki recipe: unmount, create config, swap its nested subvolume back for ours.
setup_snapper() {
  [[ $(findmnt -no FSTYPE /) == btrfs && ! -f /etc/snapper/configs/root ]] || return 0
  local separate=0
  if mountpoint -q /.snapshots; then separate=1; sudo umount /.snapshots; sudo rmdir /.snapshots; fi
  sudo snapper -c root create-config /
  if (( separate )); then
    sudo btrfs subvolume delete /.snapshots
    sudo mkdir /.snapshots
    sudo mount -a
  fi
  sudo chmod 750 /.snapshots
}

# Only install what the repos actually have, so one renamed package can't abort the whole list.
# Repo packages go through pacman, the rest (AUR) through paru. Installed ones are left alone, so this never upgrades.
# package_plan repo|aur: what this install still needs from that source.
package_plan() {
  local avail want
  avail=$(pacman -Slq | sort -u)
  want=$(comm -23 <(packages_for_install | sort -u) <(pacman -Qq | sort))
  if [[ $1 == repo ]]; then comm -12 <(echo "$want") <(echo "$avail"); else comm -23 <(echo "$want") <(echo "$avail"); fi | grep . || true
}

install_packages() {
  local repo aur
  repo=$(package_plan repo)
  aur=$(package_plan aur)
  [[ -z $repo ]] || sudo pacman -S --needed --noconfirm - <<<"$repo"
  [[ -z $aur ]] || paru -S --needed --noconfirm - <<<"$aur"
}

# Dotfiles, scripts, wallpapers and /etc files from the repo into place.
apply_files() {
  local f rel
  while IFS= read -r f; do
    rel=${f#dotfiles/*/}
    mkdir -p ~/"$(dirname "$rel")"
    cp -a "$f" ~/"$rel"
    if grep -qIF __HOME__ ~/"$rel"; then sed -i "s|__HOME__|$HOME|g" ~/"$rel"; fi
  done < <(find dotfiles -type f)
  mkdir -p ~/"$WALLPAPER_DIR" ~/.local/bin && cp -r wallpapers/. ~/"$WALLPAPER_DIR"/ && cp scripts/* ~/.local/bin/
  sudo cp -r system/. /etc/
  if is_omen; then sudo cp -r hardware/omen-8bcd/etc/. /etc/; fi
}

# Configs that differ from the repo and would be overwritten by apply_files (nagi-update asks first).
changed() {
  local f rel
  while IFS= read -r f; do
    rel=${f#dotfiles/*/}
    if [[ ! -e ~/$rel ]]; then continue; fi
    # shellcheck disable=SC2088  # a literal ~ for display, not a path
    sed "s|__HOME__|$HOME|g" "$f" | cmp -s - ~/"$rel" || printf '~/%s\n' "$rel"
  done < <(git ls-files dotfiles)
}

# The menu, then what it would install. Changes nothing.
dry_run() {
  local repo aur
  main_menu "${1:-}"
  repo=$(package_plan repo)
  aur=$(package_plan aur)
  clear; summary
  echo "From the repos ($(grep -c . <<<"$repo")):"; echo "${repo:-  nothing new}" | column -c "$(tput cols)"
  echo; echo "Built from the AUR ($(grep -c . <<<"$aur")):"; echo "${aur:-  nothing new}" | column -c "$(tput cols)"
  echo; echo "Plus GPU drivers picked by chwd. Dry run: nothing was installed."
}

# From the user database: $SHELL is only what this session started with.
use_zsh() { [[ $(getent passwd "$USER" | cut -d: -f7) == */zsh ]] || sudo chsh -s /usr/bin/zsh "$USER"; }

update() {
  [[ $EUID -ne 0 ]] || { echo "Run as your normal user (it uses sudo)."; exit 1; }
  install_packages
  use_zsh
  apply_files
  setup_editor_theme
  sudo systemctl daemon-reload
  echo "Updated. Log out and back in to pick up every change."
}

install_nagi() {
  [[ $EUID -ne 0 ]] || { echo "Run as your normal user (it uses sudo)."; exit 1; }
  # Ask for the password once and keep sudo alive until this script exits.
  sudo -v
  while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &
  main_menu "${1:-}"
  # After the menu: gum needs the bare terminal.
  exec > >(tee -a ~/nagi-install.log) 2>&1
  pacman_tweaks
  add_repos
  sudo pacman -S --needed --noconfirm snapper snap-pac limine-mkinitcpio-hook limine-snapper-sync
  install_packages
  gpu_drivers

  use_zsh

  setup_snapper
  apply_files
  setup_editor_theme

  setup_limine

  local s
  for s in "${SERVICES[@]}"; do
    systemctl cat "$s" &>/dev/null && sudo systemctl enable "$s" || echo "skip service (not installed): $s"
  done
  echo "Done. Reboot. (Log: ~/nagi-install.log)"
}

case "${1:-}" in
  ""|--all) install_nagi "${1:-}" ;;
  --dry-run) dry_run "${2:-}" ;;
  save) save ;;
  update) update ;;
  changed) changed ;;
  *) echo "usage: $0 [--all|--dry-run [--all]|save|update|changed]"; exit 1 ;;
esac
