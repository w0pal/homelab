# Where the config came from

This is a starting point assembled from public, actively used NixOS
configurations, not invented from scratch. Nothing here is copied verbatim;
options and patterns were borrowed. Verify anything you change against the
current NixOS manual and the upstream repo for the release you install.

## Sources

- `alexCranfield/nixos-homeserver` (GitHub)
  - Declarative home server on `nixos-26.05`, Docker Compose stacks as
    systemd units, default-deny firewall with `filterForward`, Docker daemon
    settings (`live-restore`, `no-new-privileges`, localhost binding), SSH
    key-only with Tailscale-restricted SSH.
  - Adopted: the shape of the compose-as-systemd pattern and the Docker
    hardening notes. Not adopted yet: their full stack module, btrfs data
    subvolumes, snapshots, and notifications (more than this host needs for
    the first test).
- `jrhahn/home-server` (GitHub)
  - Modular home server on `nixos-26.11`, zram plus a disk swapfile, a
    shareable `nixosModules` with a private `local.nix`, and an explicit
    guard that refuses to activate the placeholder reference instance.
  - Adopted: 26.11 as the stable pin, zram + disk swap, and the "do not
    deploy the placeholder" habit (hence the fake UUIDs in
    `hardware-configuration.nix`).
- NixOS 26.11 release notes / blog (nixos.org)
  - Release naming and the 26.05 "Yarara" / 26.11 "Zokor" versioning; the
    `services.redis` option rename seen while evaluating.
- NixOS manual (nixos.org/manual)
  - Standard module options used here: `services.tailscale`,
    `services.redis.servers`, `virtualisation.docker`,
    `boot.loader.grub`, `nix.gc`, `zramSwap`.

## Notes

- The flake pins `nixos-26.11`, not `nixpkgs-unstable`, so the test branch
  matches a supported stable release rather than a moving target.
- The compose stacks in `~/homelab/podman` and `~/homelab/monitoring` are not
  converted yet. When they are, use the compose-file-to-systemd-unit pattern
  above rather than adding a container per service by hand.
- Secrets are intentionally absent. Add sops-nix/agenix before putting real
  `.env` values in the repo.