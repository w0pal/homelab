#!/bin/sh
# Make storage mount roots and directories writable by the homelab user.
# Run with root: doas ./scripts/fix-storage-perms.sh [optional path ...]
set -eu

REPO_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

USER_NAME=${SUDO_USER:-${DOAS_USER:-$(id -un)}}
if [ "$USER_NAME" = root ] && [ -d "$REPO_DIR" ]; then
  repo_owner=$(stat -c %U "$REPO_DIR" 2>/dev/null || true)
  if [ -n "$repo_owner" ] && [ "$repo_owner" != root ]; then
    USER_NAME=$repo_owner
  fi
fi
HOME_DIR=$(getent passwd "$USER_NAME" 2>/dev/null | cut -d: -f6 || true)
[ -n "$HOME_DIR" ] || HOME_DIR="/home/$USER_NAME"

if [ "$(id -u)" -ne 0 ]; then
  echo "This script needs root. Run: doas $0" >&2
  exit 1
fi

for dir in /mnt/backup-ssd /mnt/usb-sda /mnt/backup /mnt/backup/gdrive /mnt/backup-ssd/nextcloud; do
  [ -d "$dir" ] || continue
  echo "fixing $dir for $USER_NAME"
  chown "$USER_NAME:$USER_NAME" "$dir"
  chmod 775 "$dir"
  if command -v setfacl >/dev/null 2>&1; then
    # uid 33 is the Nextcloud container's www-data user.
    setfacl -m u:33:rwx -m u:"$USER_NAME":rwx -m d:u:33:rwx -m d:u:"$USER_NAME":rwx "$dir" 2>/dev/null || true
  fi
done

# Directory ACLs are what allow move and copy inside existing trees.
# This covers ~/storage symlinks to /mnt/backup, /mnt/backup-ssd and /mnt/usb-sda.
if command -v setfacl >/dev/null 2>&1; then
  for root in /mnt/backup/gdrive /mnt/backup-ssd/nextcloud /mnt/usb-sda "$HOME_DIR/storage"; do
    [ -d "$root" ] || continue
    echo "setting ACLs on directories under $root"
    find "$root" -type d -exec setfacl -m u:33:rwx -m u:"$USER_NAME":rwx -m d:u:33:rwx -m d:u:"$USER_NAME":rwx {} + 2>/dev/null || true
  done

  # Optional paths get file ACLs too, for overwriting existing files.
  for extra in "$@"; do
    [ -e "$extra" ] || continue
    echo "setting ACLs on $extra"
    setfacl -R -m u:33:rwX -m u:"$USER_NAME":rwX "$extra" 2>/dev/null || true
    setfacl -R -m d:u:33:rwx -m d:u:"$USER_NAME":rwx "$extra" 2>/dev/null || true
  done
fi

echo "done"
