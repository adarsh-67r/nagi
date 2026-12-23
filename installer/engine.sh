#!/usr/bin/env bash
# Install nagi from the live ISO onto a whole disk:  engine.sh <answers file> [--dry-run]
# Asks nothing: menu.sh collects the answers. ERASES the disk named in the answers file.
# METHOD: offline uses only what's on the ISO; online also updates everything and installs drivers.
# Answers, one KEY=value per line: METHOD DISK HOSTNAME USERNAME FULLNAME PASSWORD_HASH LOCALE TIMEZONE LAYOUT
set -euo pipefail
cd "$(dirname "$0")/.."
source lib/dotfiles.sh

LIVE=/run/archiso/airootfs  # the read-only live image
T=/mnt
MIN_GIB=25
SUBVOLUMES=(@:/ @home:/home @root:/root @srv:/srv @cache:/var/cache @tmp:/var/tmp @log:/var/log)

die() { echo "ERROR: $*" >&2; exit 1; }
step() { printf '\n== %s\n' "$*"; }
in_target() { arch-chroot "$T" "$@"; }

declare -A A=()
while IFS='=' read -r key value; do [[ -z $key ]] || A[$key]=$value; done < "${1:?usage: $0 <answers file> [--dry-run]}"
dry=${2:-}
[[ -z $dry || $dry == --dry-run ]] || die "unknown option: $dry"

# --- checks: nothing is written before all of these pass
for key in METHOD DISK HOSTNAME USERNAME PASSWORD_HASH LOCALE TIMEZONE LAYOUT; do [[ -n ${A[$key]:-} ]] || die "missing answer: $key"; done
[[ ${A[METHOD]} =~ ^(online|offline)$ ]] || die "METHOD must be online or offline"
[[ ${A[METHOD]} == offline ]] || nm-online -q -t 10 || die "no internet; connect first or choose the offline install"
[[ ${A[USERNAME]} =~ ^[a-z_][a-z0-9_-]{0,31}$ ]] || die "invalid username: ${A[USERNAME]}"
[[ ${A[HOSTNAME]} =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$ ]] || die "invalid computer name: ${A[HOSTNAME]}"
[[ ${A[FULLNAME]:-} != *[:,]* ]] || die "the name can't contain : or ,"
[[ ${A[PASSWORD_HASH]} =~ ^\$6\$[a-zA-Z0-9./]+\$[a-zA-Z0-9./]+$ ]] || die "PASSWORD_HASH must be a SHA-512 crypt hash"
[[ ${A[TIMEZONE]} != *..* && -f /usr/share/zoneinfo/${A[TIMEZONE]} ]] || die "unknown time zone: ${A[TIMEZONE]}"
grep -q "^${A[LOCALE]//./\\.} UTF-8" /usr/share/i18n/SUPPORTED || die "unknown language: ${A[LOCALE]}"
[[ ${A[LAYOUT]} =~ ^[a-z]+$ ]] || die "invalid keyboard layout: ${A[LAYOUT]}"
disk=${A[DISK]}
[[ $EUID == 0 ]] || die "run as root"
[[ -d $LIVE/usr ]] || die "this only runs from the nagi live ISO"
[[ -d /sys/firmware/efi ]] || die "this computer started in BIOS mode. nagi needs UEFI: turn it on in the firmware settings"
[[ -b $disk && $(lsblk -dnro TYPE "$disk") == disk ]] || die "not a disk: $disk"
[[ $(lsblk -dnro RO "$disk") == 0 ]] || die "$disk is read-only"
(( $(lsblk -dnbro SIZE "$disk") >= MIN_GIB << 30 )) || die "$disk is smaller than $MIN_GIB GiB"
if lsblk -nro FSTYPE "$disk" | grep -qx iso9660; then die "$disk is the nagi installer itself"; fi
[[ -z $(lsblk -nro MOUNTPOINTS "$disk" | tr -d '[:space:]') ]] || die "$disk is in use; unmount it first"
if lsblk -nro TYPE "$disk" | grep -qvxE 'disk|part'; then die "$disk has open encrypted, RAID or LVM volumes; close them first"; fi
if mountpoint -q "$T"; then die "$T is already in use"; fi

if [[ -n $dry ]]; then
  echo "Dry run, nothing was changed. This would erase $disk and create:"
  echo "  1. 4 GiB boot partition (FAT32)"
  echo "  2. the rest for nagi (btrfs: ${SUBVOLUMES[*]})"
  exit 0
fi

finish() {
  local code=$?
  if mountpoint -q "$T"; then umount -R "$T" || true; fi
  (( code == 0 )) || printf '\nThe installation did NOT finish. %s was already changed if a step above says so.\n' "$disk" >&2
}
trap finish EXIT

step "Erasing $disk"
wipefs -af "$disk"
sfdisk --wipe always --wipe-partitions always "$disk" <<'EOT'
label: gpt
size=4GiB, type=U, name=nagi-boot
type=L, name=nagi
EOT
udevadm settle
mapfile -t parts < <(lsblk -lnpo NAME,TYPE "$disk" | awk '$2 == "part" {print $1}' | sort -V)
(( ${#parts[@]} == 2 )) || die "expected 2 partitions on $disk, found ${#parts[@]}"
boot=${parts[0]} root=${parts[1]}
mkfs.fat -F32 -n NAGI_BOOT "$boot"
mkfs.btrfs -f -L nagi "$root"
udevadm settle
root_uuid=$(blkid -s UUID -o value "$root") boot_uuid=$(blkid -s UUID -o value "$boot")

mount "$root" "$T"
for s in "${SUBVOLUMES[@]}"; do btrfs subvolume create "$T/${s%%:*}"; done
umount "$T"
fstab=""
for s in "${SUBVOLUMES[@]}"; do
  opts="subvol=/${s%%:*},noatime,compress=zstd:1"
  mount --mkdir -o "$opts" "$root" "$T${s#*:}"
  fstab+="UUID=$root_uuid ${s#*:} btrfs $opts 0 0"$'\n'
done

step "Copying nagi"
rsync -aHAX --info=progress2 "$LIVE/" "$T/"
mount --mkdir -o umask=0077 "$boot" "$T/boot"
fstab+="UUID=$boot_uuid /boot vfat umask=0077 0 2"$'\n'"tmpfs /tmp tmpfs noatime,mode=1777 0 0"
printf '%s\n' "$fstab" > "$T/etc/fstab"

step "Removing the live-only parts"
in_target userdel -r live
rm -r "$T/etc/systemd/system/cosmic-greeter.service.d" "$T/etc/systemd/system-generators"
rm "$T"/etc/{sudoers.d/live,greetd/nagi-live.toml,mkinitcpio.conf.d/archiso.conf} \
  "$T"/etc/systemd/{logind,journald}.conf.d/live.conf "$T"/etc/systemd/system/{,multi-user.target.wants/}pacman-init.service \
  "$T/usr/share/applications/nagi-install.desktop"

step "Setting up the system"
rm -f "$T/etc/machine-id"
systemd-machine-id-setup --root="$T"  # Limine names its boot folders after this
echo "${A[HOSTNAME]}" > "$T/etc/hostname"
ln -sf "/usr/share/zoneinfo/${A[TIMEZONE]}" "$T/etc/localtime"
printf '%s UTF-8\n' en_US.UTF-8 "${A[LOCALE]}" | sort -u >> "$T/etc/locale.gen"
in_target locale-gen
echo "LANG=${A[LOCALE]}" > "$T/etc/locale.conf"
keymap=us
if localectl list-keymaps | grep -qx "${A[LAYOUT]}"; then keymap=${A[LAYOUT]}; fi
echo "KEYMAP=$keymap" > "$T/etc/vconsole.conf"
cp -r system/. "$T/etc/"
if [[ $(cat /sys/class/dmi/id/board_name 2>/dev/null) == 8BCD ]]; then cp -r hardware/omen-8bcd/etc/. "$T/etc/"; fi
echo '%wheel ALL=(ALL:ALL) ALL' > "$T/etc/sudoers.d/wheel"
chmod 440 "$T/etc/sudoers.d/wheel"
in_target pacman-key --init
in_target pacman-key --populate

user=${A[USERNAME]} home=/home/${A[USERNAME]}
in_target useradd -m -G wheel -s /usr/bin/zsh -c "${A[FULLNAME]:-}" "$user"
printf '%s:%s\n' "$user" "${A[PASSWORD_HASH]}" | in_target chpasswd -e
copy_dotfiles "$T$home" "$home"
sed -i "s/layout: \"[^\"]*\"/layout: \"${A[LAYOUT]}\"/" "$T$home/.config/cosmic/com.system76.CosmicComp/v1/xkb_config"
install -Dm755 -t "$T$home/.local/bin" scripts/*
in_target chown -R "$user:" "$home"

step "Installing the boot menu"
cat > "$T/etc/default/limine" <<EOT
ESP_PATH="/boot"
KERNEL_CMDLINE[default]+="quiet nowatchdog rw rootflags=subvol=/@ root=UUID=$root_uuid"
BOOT_ORDER="*, *lts, *fallback, Snapshots"
TARGET_OS_NAME="nagi"
EOT
in_target pacman -R --noconfirm mkinitcpio-archiso syslinux arch-install-scripts
echo 'HOOKS+=(sd-btrfs-overlayfs)' > "$T/etc/mkinitcpio.conf.d/nagi.conf"  # lets read-only snapshots boot
in_target bash -c 'pacman -U --noconfirm /usr/share/nagi/offline/*.pkg.tar.zst'
# The live image's own kernel copies; Limine keeps its kernels in a folder of their own.
rm -f "$T"/boot/{vmlinuz,initramfs}-linux-cachyos*

step "Turning on snapshots"
# Installing cachyos-snapper-support set snapper up, but with its own settings instead of nagi's.
cp system/snapper/configs/root "$T/etc/snapper/configs/root"
in_target systemctl enable limine-snapper-sync.service

if [[ ${A[METHOD]} == online ]]; then
  step "Updating and installing drivers"
  # The driver packages must match the newest kernel, so update first.
  if ! { in_target pacman -Syu --noconfirm && in_target chwd -a; }; then
    echo "WARNING: this failed. nagi still works; after restarting run: sudo pacman -Syu && sudo chwd -a"
  fi
  in_target runuser -u "$user" -- git clone -q https://github.com/adarsh-67r/nagi "$home/nagi" \
    || echo "WARNING: could not download the nagi repo; nagi-update needs it in ~/nagi"
else
  echo "Offline install: after restarting, connect and run: sudo pacman -Syu && sudo chwd -a"
fi

step "Finishing the boot menu"
# This disk is only nagi's, so also use the standard fallback path: some firmware forgets boot entries.
in_target limine-install --fallback
in_target limine-mkinitcpio
[[ -s $T/boot/EFI/BOOT/BOOTX64.EFI ]] || die "the boot loader is missing"
grep -q "$root_uuid" "$T/boot/limine.conf" || die "the boot menu has no nagi entry"
rm -r "$T/usr/share/nagi"
sync
umount -R "$T"
step "Done"
