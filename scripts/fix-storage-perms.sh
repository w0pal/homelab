#!/bin/sh
# Make the external storage mount roots writable by the homelab user.
# Run with root: doas ./scripts/fix-storage-perms.sh
set -eu

REPO_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

USER_NAME=${SUDO_USER:-${DOAS_USER:-$(id -un)}}
if [ "$USER_NAME" = root ] && [ -d "$REPO_DIR" ]; then
  repo_owner=$(stat -c %U "$REPO_DIR" 2>/dev/null || true)
  if [ -n "$repo_owner" ] && [ "$repo_owner" != root ]; then
    USER_NAME=$repo_owner
  fi
fi

if [ "$(id -u)" -ne 0 ]; then
  echo "This script needs root. Run: doas $0" >&2
  exit 1
fi

for dir in /mnt/backup-ssd /mnt/usb-sda /mnt/backup /mnt/backup/gdrive; do
  [ -d "$dir" ] || continue
  echo "fixing $dir for $USER_NAME"
  chown "$USER_NAME:$USER_NAME" "$dir"
  chmod 775 "$dir"
  if command -v setfacl >/dev/null 2>&1; then
    # uid 33 is the Nextcloud container's www-data user.
    setfacl -m u:33:rwx -m d:u:33:rwx "$dir" 2>/dev/null || true
  fi
done

echo "done"
