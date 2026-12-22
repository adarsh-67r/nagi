#!/usr/bin/env bash
# The nagi installer's questions. Writes the answers to a file and hands it to engine.sh after one final confirmation.
#   menu.sh [--dry-run]
set -euo pipefail
here=$(realpath "$(dirname "$0")")
[[ $EUID == 0 ]] || exec sudo bash "$here/menu.sh" "$@"
source "$here/../lib/ui.sh"
source "$here/fixes.sh"
ui_colors
answers=""
trap '[[ -z $answers ]] || rm -f "$answers"; read -rsp $'"'"'\nPress Enter to close.'"'"' || true' EXIT

page() { clear; banner "Install nagi"; }
# ask <title> <gum input options...>: repeats until something is typed; Esc leaves the installer.
ask() { local v="" title=$1; shift; while [[ -z $v ]]; do v=$(gum input --header "$title" "$@") || exit 1; done; echo "$v"; }

page
[[ -d /sys/firmware/efi ]] || { echo "This computer started in BIOS mode. nagi needs UEFI: turn it on in the firmware settings."; exit 1; }
# After a fix, start again so the new files are used. FIX.txt being there means that already happened.
if [[ ! -e $here/../FIX.txt ]] && offer_fix "$(realpath "$here/..")"; then trap - EXIT; exec bash "$here/menu.sh" "$@"; fi

online="Online   newest packages and the right graphics drivers (recommended)"
offline="Offline  only what is on this USB stick; update later"
while true; do
  method=$(gum choose --header "How to install" "$online" "$offline") || exit 1
  if [[ $method == "$offline" ]]; then method=offline; break; fi
  if nm-online -q -t 5; then method=online; break; fi
  echo "No internet. Connect from the panel at the top right and try again, or choose Offline."
done
page

locale=$(awk '/UTF-8$/ {print $1}' /usr/share/i18n/SUPPORTED | grep -F . | gum filter --header "Language" --value en_US --height 12) || exit 1
page; layout=$(localectl list-x11-keymap-layouts | gum filter --header "Keyboard layout" --value us --height 12) || exit 1
page; timezone=$(timedatectl list-timezones | gum filter --header "Time zone (type your city)" --height 12) || exit 1

page
# Whole disks only, without the installer's own USB stick.
mapfile -t disks < <(lsblk -dnpo NAME,TYPE | awk '$2 == "disk" {print $1}' | grep -vE '/(zram|loop|fd)' | while read -r d; do
  lsblk -nro FSTYPE "$d" | grep -qx iso9660 || lsblk -dnpo NAME,SIZE,MODEL "$d"
done)
(( ${#disks[@]} )) || { echo "No disk found to install on."; exit 1; }
disk=$(gum choose --header "Disk to install on. EVERYTHING on it will be erased." "${disks[@]}") || exit 1
disk=${disk%% *}

page
fullname=$(gum input --header "Your name (optional)") || exit 1
while true; do
  username=$(ask "Username" --value "$(tr '[:upper:]' '[:lower:]' <<<"${fullname%% *}" | tr -cd 'a-z0-9')") || exit 1
  [[ $username =~ ^[a-z_][a-z0-9_-]{0,31}$ ]] && break
  echo "Use small letters, numbers, - and _, starting with a letter."
done
while true; do
  password=$(ask "Password" --password)
  [[ $(ask "Password again" --password) == "$password" ]] && break
  echo "The passwords don't match, try again."
done
while true; do
  hostname=$(ask "Computer name" --value nagi) || exit 1
  [[ $hostname =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$ ]] && break
  echo "Use letters, numbers and -."
done

umask 077
answers=$(mktemp /run/nagi-answers.XXXXXX)
cat > "$answers" <<EOT
METHOD=$method
DISK=$disk
HOSTNAME=$hostname
USERNAME=$username
FULLNAME=$fullname
PASSWORD_HASH=$(openssl passwd -6 -stdin <<<"$password")
LOCALE=$locale
TIMEZONE=$timezone
LAYOUT=$layout
EOT
bash "$here/engine.sh" "$answers" --dry-run >/dev/null  # shows the reason and stops if the answers can't work

page
echo "On $disk now, all of it will be ERASED:"; lsblk -o NAME,SIZE,FSTYPE,LABEL "$disk"
echo; echo "Afterwards: 4 GiB boot partition, the rest for nagi (btrfs, with snapshots)."
echo; printf '%-10s %s\n' Install "$method" User "$username" Computer "$hostname" Language "$locale" Keyboard "$layout" "Time zone" "$timezone"; echo
if [[ ${1:-} == --dry-run ]]; then echo "Dry run: nothing was changed."; exit 0; fi
gum confirm --default=no --affirmative "Erase and install" --negative "Cancel" "Erase $disk and install nagi?" || { echo "Cancelled. Nothing was changed."; exit 0; }

if bash "$here/engine.sh" "$answers" 2>&1 | tee /var/log/nagi-install.log; then
  if gum confirm "nagi is installed. Restart now? (remove the USB stick when the screen goes dark)"; then systemctl reboot; fi
else
  echo "Installing failed. The log is in /var/log/nagi-install.log"
  exit 1
fi
