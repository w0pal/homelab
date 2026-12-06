#!/bin/sh
# Apply pinned npm-global versions from origin/main and restart 9router when
# its version changes. Run from root's crontab, or once with doas.
set -eu

REPO=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
USER_NAME=${SUDO_USER:-${DOAS_USER:-$(id -un)}}
if [ "$USER_NAME" = root ] && [ -d "$REPO" ]; then
  repo_owner=$(stat -c %U "$REPO" 2>/dev/null || true)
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

exec 9>/run/apply-npm-pins.lock
/usr/bin/flock -n 9 || exit 0

NODE="$HOME_DIR/.nix-profile/bin/node"
NPM="$HOME_DIR/.nix-profile/bin/npm"
NPM_ROOT="$HOME_DIR/.npm-global/lib/node_modules"
DESIRED=$(mktemp /run/npm-pins-desired.XXXXXX)
trap 'rm -f "$DESIRED"' EXIT INT TERM

# Prefer the merged branch, even if the local checkout has not pulled yet.
if ! su - "$USER_NAME" -c "cd '$REPO' && git fetch --quiet origin main" 2>/dev/null; then
  echo "git fetch failed; using local manifest"
fi
if ! su - "$USER_NAME" -c "cd '$REPO' && git show origin/main:configs/npm-global/package.json" > "$DESIRED" 2>/dev/null; then
  cp "$REPO/configs/npm-global/package.json" "$DESIRED"
fi

MISMATCH=$("$NODE" - "$DESIRED" "$NPM_ROOT" <<'NODE'
const fs = require('fs');
const path = require('path');
const desired = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const root = process.argv[3];
for (const [name, version] of Object.entries(desired.dependencies || {})) {
  let installed = '';
  try {
    installed = JSON.parse(fs.readFileSync(path.join(root, name, 'package.json'), 'utf8')).version;
  } catch (_) {}
  if (installed !== version) console.log(`${name}@${version}`);
}
NODE
)

if [ -z "$MISMATCH" ]; then
  exit 0
fi

PKGS=$(printf '%s\n' "$MISMATCH" | tr '\n' ' ' | sed 's/[[:space:]]*$//')

echo "$(date '+%F %T') installing: $PKGS"

if printf '%s\n' "$MISMATCH" | grep -q '^9router@'; then
  rc-service 9router stop >/dev/null 2>&1 || true
fi

su - "$USER_NAME" -c "export NIX_REMOTE=local; '$NPM' install -g --prefix '$HOME_DIR/.npm-global' --no-audit --no-fund $PKGS"
su - "$USER_NAME" -c "'$NPM' install-scripts approve --all --allow-scripts-pin --prefix '$HOME_DIR/.npm-global'" >/dev/null 2>&1 || true

if printf '%s\n' "$MISMATCH" | grep -q '^9router@'; then
  rc-service 9router start >/dev/null 2>&1 || true
fi

su - "$USER_NAME" -c "cd '$REPO' && sh scripts/sync-npm-global.sh" >/dev/null 2>&1 || true
