#!/usr/bin/env bash
# Keep homepc's Ghostty palette in sync with its wallpaper, and keep a copy of
# the resulting palette on this (homelab) machine.
#
# Default: if homepc already has a complete explicit palette in
# ~/.config/ghostty/config, read it and do not touch it. Use --force to
# regenerate from ~/.config/background and push a new config.
#
# No packages are installed on homepc; this only writes a Ghostty config file.
set -euo pipefail

HOMEP="${HOMEP:-homepc@192.168.0.174}"
WALL_REMOTE="${WALL_REMOTE:-/var/home/homepc/.config/background}"
FORCE=0
[ "${1:-}" = "--force" ] && FORCE=1

if [ "$(id -u)" -eq 0 ]; then
  echo "Run this as your normal user, not root/doas: it only needs SSH access to homepc." >&2
  exit 1
fi

# Use BatchMode only when there is no terminal, so an interactive run can
# fall back to a password prompt if the SSH key isn't authorized.
ssh_homep() {
  local opts=(-o ConnectTimeout=10)
  if [ ! -t 0 ]; then opts+=(-o BatchMode=yes); fi
  ssh "${opts[@]}" "$HOMEP" "$@"
}

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

valid_palette() {
  python3 - "$1" <<'PY'
import re
import sys

text = open(sys.argv[1]).read()

def get(key):
    m = re.search(r'^\s*' + key + r'\s*=\s*(#[0-9A-Fa-f]{6})\s*$', text, re.M)
    return m.group(1).upper() if m else ''

pal = {
    int(m.group(1)): m.group(2).upper()
    for m in re.finditer(
        r'^\s*palette\s*=\s*(\d+)\s*=\s*(#[0-9A-Fa-f]{6})\s*$', text, re.M
    )
}

bg, fg = get('background'), get('foreground')
sys.exit(0 if bg and fg and all(i in pal for i in range(16)) else 1)
PY
}

if [ "$FORCE" -eq 0 ]; then
  if ssh_homep 'cat ~/.config/ghostty/config 2>/dev/null || true' > "$TMP/remote.cfg" \
     && valid_palette "$TMP/remote.cfg"; then
    echo "Reading homepc's explicit Ghostty palette (leaving it unchanged)."
    cp "$TMP/remote.cfg" "$TMP/palette.cfg"
  else
    FORCE=1
  fi
fi

if [ "$FORCE" -eq 1 ]; then
  echo "Generating a Ghostty palette from homepc's wallpaper..."
  ssh_homep "cat '$WALL_REMOTE'" > "$TMP/wall.jpg"

  # Pick the most saturated non-neutral dominant color as the matugen source.
  magick "$TMP/wall.jpg" -resize 400x -colors 12 -format %c histogram:info: > "$TMP/hist.txt"
  SRC="$(python3 - "$TMP/hist.txt" <<'PY'
import colorsys
import re
import sys

rows = []
for line in open(sys.argv[1]):
    m = re.match(
        r'\s*(\d+):.*\([\d.]+,[\d.]+,[\d.]+\)\s*#([0-9A-Fa-f]{6})', line
    )
    if not m:
        continue
    count = int(m.group(1))
    hexv = m.group(2).upper()
    r, g, b = (int(hexv[i:i + 2], 16) for i in (0, 2, 4))
    _, sat, val = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    rows.append((count, sat, val, r, g, b))

# Ignore near-white/near-black; prefer saturated color, then frequency.
cand = [x for x in rows if min(x[3], x[4], x[5]) < 200 and max(x[3], x[4], x[5]) > 40]
if not cand:
    cand = rows
best = max(cand, key=lambda x: (x[1], x[0]))
print(f'#{best[3]:02X}{best[4]:02X}{best[5]:02X}')
PY
)"
  echo "Source color: $SRC"

  nix --extra-experimental-features 'nix-command flakes' run nixpkgs#matugen -- \
    color hex "$SRC" -t scheme-tonal-spot -j hex > "$TMP/scheme.json"

  # Map matugen base16 to ANSI 0-15. These are indices; nvim/tmux send the
  # indices and Ghostty renders this palette.
  python3 - "$TMP/scheme.json" > "$TMP/palette.cfg" <<'PY'
import json
import sys

b = json.load(open(sys.argv[1]))['base16']

def c(i):
    return b[f'base{i:02x}']['dark']['color'].upper()

# 0 bg, 1 red, 2 green, 3 yellow, 4 blue, 5 magenta, 6 cyan, 7 fg,
# 8 bright black, 9-14 bright variants, 15 bright fg.
palette = [
    c(0), c(8), c(11), c(9), c(10), c(12), c(13), c(7),
    c(3), c(8), c(11), c(9), c(10), c(12), c(13), c(7),
]

print('# Generated on takamatsu from homepc wallpaper.')
print(f'background = {c(0)}')
print(f'foreground = {c(7)}')
print()
for i, color in enumerate(palette):
    print(f'palette = {i}={color}')
PY

  ssh_homep \
    'mkdir -p ~/.config/ghostty && cat > ~/.config/ghostty/config' < "$TMP/palette.cfg"
  echo "Pushed ~/.config/ghostty/config to homepc."
fi

# Read the palette back and keep a copy on the homelab.
ssh_homep 'cat ~/.config/ghostty/config 2>/dev/null || true' > "$TMP/palette.cfg"
if ! valid_palette "$TMP/palette.cfg"; then
  echo "ERROR: homepc's Ghostty config does not contain a complete palette." >&2
  exit 1
fi

mkdir -p "$HOME/.cache/homelab"
python3 - "$TMP/palette.cfg" > "$HOME/.cache/homelab/ghostty-palette.env" <<'PY'
import re
import sys

text = open(sys.argv[1]).read()

def get(key):
    m = re.search(r'^\s*' + key + r'\s*=\s*(#[0-9A-Fa-f]{6})\s*$', text, re.M)
    return m.group(1).upper() if m else ''

pal = {
    int(m.group(1)): m.group(2).upper()
    for m in re.finditer(
        r'^\s*palette\s*=\s*(\d+)\s*=\s*(#[0-9A-Fa-f]{6})\s*$', text, re.M
    )
}

print(f'BG={get("background")}')
print(f'FG={get("foreground")}')
for i in range(16):
    print(f'C{i}={pal[i]}')
PY

echo "Wrote $HOME/.cache/homelab/ghostty-palette.env"
echo "nvim/tmux on the homelab send ANSI indices; Ghostty resolves them."
echo "Reopen or restart a Ghostty window so existing sessions pick up the palette."