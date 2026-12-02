#!/usr/bin/env bash
set -euo pipefail

HOST="${HOST:-x270}"
DISK="${DISK:-/dev/nvme0n1}"
export NIX_CONFIG="experimental-features = nix-command flakes"

say() { printf '\e[1;34m==>\e[0m %s\n' "$*"; }
die() { printf '\e[1;31merror:\e[0m %s\n' "$*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "run as root: sudo $0"
[[ -d /sys/firmware/efi ]] || die "not booted in UEFI mode"
[[ -b $DISK ]] || die "$DISK not found (set DISK=/dev/...)"

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[[ -f $SRC/flake.nix ]] || die "run this script from inside the nixos-config repository"

nixeval() { nix eval --raw "$SRC#nixosConfigurations.$HOST.config.$1"; }
nixbuild() { nix build --no-link --print-out-paths "$SRC#nixosConfigurations.$HOST.$1"; }

say "reading configuration for $HOST"
# shellcheck disable=SC2016 # Nix, not shell
USERNAME="$(nix eval --raw "$SRC#nixosConfigurations.$HOST.config.users.users" \
  --apply 'us: builtins.head (builtins.filter (n: us.${n}.isNormalUser) (builtins.attrNames us))')"
FLAKE_DIR="$(nixeval programs.nh.flake)"          # e.g. /home/max/NixOS
CFG_DISK="$(nixeval disko.devices.disk.main.device)"
[[ $CFG_DISK == "$DISK" ]] || die "disko.nix targets $CFG_DISK but DISK=$DISK; edit modules/hosts/$HOST/disko.nix"

curl -fsS --max-time 10 https://cache.nixos.org >/dev/null || die "no internet connection"

echo
lsblk -o NAME,SIZE,MODEL "$DISK"
echo
read -rp "ALL DATA ON $DISK WILL BE ERASED. Type 'yes' to continue: " ok
[[ $ok == yes ]] || die "aborted"

# --- password for $USERNAME --------------------------------------------------
while true; do
  read -rsp "Password for $USERNAME: " pw1; echo
  read -rsp "Repeat password: " pw2; echo
  [[ -n $pw1 && $pw1 == "$pw2" ]] && break
  echo "passwords empty or do not match, try again"
done
HASH="$(printf '%s' "$pw1" | "$(nixbuild "pkgs.mkpasswd^out")/bin/mkpasswd" -m sha-512 --stdin)"
unset pw1 pw2

# --- partition, format, mount -------------------------------------------------
say "partitioning $DISK with disko"
"$(nixbuild config.system.build.destroyFormatMount)/bin/disko-destroy-format-mount" --yes-wipe-all-disks

# --- seed /persistent ---------------------------------------------------------
say "seeding /persistent"
P=/mnt/persistent
install -d -m 0700 "$P/passwords"
printf '%s\n' "$HASH" > "$P/passwords/$USERNAME"
chmod 0600 "$P/passwords/$USERNAME"

install -d -m 0755 "$P/etc"
tr -d '-' < /proc/sys/kernel/random/uuid > "$P/etc/machine-id"

# the configuration itself, where nh expects it
DEST="$P$FLAKE_DIR"
install -d "$(dirname "$DEST")"
cp -a --no-preserve=ownership "$SRC/." "$DEST/"

# --- install ------------------------------------------------------------------
say "installing NixOS ($HOST)"
nixos-install --flake "$DEST#$HOST" --no-root-passwd --no-channel-copy

# hand the home directory (and the config repo) to the user
USER_UID="$(nixos-enter --root /mnt -c "id -u $USERNAME")"
USER_GID="$(nixos-enter --root /mnt -c "id -g $USERNAME")"
chown -R "$USER_UID:$USER_GID" "$P/home/$USERNAME"

say "done. Remove the USB stick and reboot."
