#!/usr/bin/env bash
# Read homepc's Ghostty palette (the palette the terminal itself is using).
# Prints BG=..., FG=..., C0..C15 hex values. Fails if the config has no
# complete explicit palette.
set -euo pipefail

HOMEP="${HOMEP:-homepc@192.168.0.174}"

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

cfg="$(ssh_homep 'cat ~/.config/ghostty/config 2>/dev/null || true')"

python3 - "$cfg" <<'PY'
import re
import sys

text = sys.argv[1]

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
missing = [i for i in range(16) if i not in pal]

if not bg or not fg or missing:
    print('No complete explicit Ghostty palette on homepc.', file=sys.stderr)
    if missing:
        print('Missing palette slots: ' + ', '.join(map(str, missing)), file=sys.stderr)
    sys.exit(1)

print(f'BG={bg}')
print(f'FG={fg}')
for i in range(16):
    print(f'C{i}={pal[i]}')
PY