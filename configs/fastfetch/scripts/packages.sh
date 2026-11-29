#!/bin/sh
# Print package counts for fastfetch. Works with the Nix-built fastfetch,
# whose package detector has Nix support compiled out.
set -eu

# The Nix fastfetch wrapper exports an LD_LIBRARY_PATH that breaks host musl
# binaries. Clear it before calling apk and nix-store.
unset LD_LIBRARY_PATH || true

apk_count=$(/sbin/apk info 2>/dev/null | wc -l | tr -d ' ')

nix_count=0
if [ -x /usr/bin/nix-store ] && [ -e "$HOME/.nix-profile" ]; then
  nix_count=$(NIX_REMOTE=local /usr/bin/nix-store --query --requisites "$HOME/.nix-profile" 2>/dev/null | while IFS= read -r p; do
    n=${p##*/}
    case "$n" in
      nixos-system-nixos-*|*-doc|*-man|*-info|*-dev|*-bin) continue ;;
    esac
    [ -d "$p" ] || continue
    printf '%s\n' "$n"
  done | grep -E '[0-9]+\.[0-9]+' | wc -l | tr -d ' ')
fi

printf '%s (apk), %s (nix)\n' "$apk_count" "$nix_count"
