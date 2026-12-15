# Migrating takamatsu from Alpine/OpenRC to NixOS

Target: `nixosConfigurations.takamatsu` in `nixos/flake.nix`.
NixOS is glibc + systemd by default; this flake does not opt into musl or
another init. Docker stays available (`virtualisation.docker`), so existing
compose files can move over with minimal changes.

## 1. What actually changes

- Host userspace: apk/OpenRC/Alpine userspace -> NixOS, systemd, nixpkgs
  glibc. The kernel, firmware and userspace all come from the store.
- `/nix/store` + generations: every rebuild is a generation, GRUB can boot
  the previous one. Rollback is `nixos-rebuild switch --rollback` or picking
  the old generation at boot.
- `~/homelab/flake.nix` currently pins CLI tools only. `nixos/` is the host
  configuration; keep the two flakes separate so the userland profile keeps
  working until the switch.
- Docker/podman containers are not "converted" automatically. Images,
  volumes and compose files carry over; the process supervision moves to
  systemd units or docker/podman services.

## Target release

NixOS has no LTS branch; each stable gets about seven months of updates. As
of 2026-12-15, 26.11 "Zokor" is the current stable and 26.05 "Yarara" reaches
end of life on 2026-12-31. This branch pins `nixos-26.11` for a server. If
you specifically need Yarara, change the flake input and `system.stateVersion`
back to 26.05 and accept the shorter support window.

## 2. Before you touch the machine (do not skip)

1. Inventory:
   - `docker ps -a`, `podman ps -a`, `docker volume ls`, `docker image ls`
   - `rc-status default`, `crontab -l`, `ss -ltnp`
   - `/etc/init.d` custom units and their env files
   - Dokploy: list deployed apps and their compose files/definitions. Dokploy
     keeps app state in its own container/DB; export or recreate it by hand.
2. Back up to `/mnt/backup-ssd` (400G, ~7% used). **Not** `/mnt/backup`
   (17.7G md0, 70% full - it is a mirror/scratch, not a backup target).
   At minimum: `/home/tomori` (include `node_modules` for the app projects),
   `/etc`, `/root`, `/var/lib/docker` or per-DB dumps, and the wordcraft
   data under `/mnt/backup` + `/mnt/usb-sda`.
3. Dump databases while running (`pg_dumpall`, `mysqldump`) - a hot
   `/var/lib/docker` tar is worse than a dump.
4. Check space: root is 230G with ~93G used; the SSD target has room.

## 3. Install (downtime)

1. Boot a NixOS installer (live ISO). If the box is remote, use the
   provider's console/KVM.
2. Partition/format: ESP ~1G (vfat), root ext4 (rest), swap. Keep
   `/mnt/backup` and `/mnt/usb-sda` as separate mounts if wordcraft needs
   them - they are separate disks, not part of the root.
3. Generate the real hardware config and replace the placeholder:
   `nixos-generate-config --dir /etc/nixos`
4. Get this repo onto the installer/root, then:
   `nixos-install --flake /path/to/homelab/nixos#takamatsu`
5. First boot. SSH password auth is intentionally off, so either log in on
   the console and `passwd`, or put your real public key in
   `configuration.nix` before installing. Then:
   `nixos-rebuild switch --flake /path/to/homelab/nixos#takamatsu`
6. Restore data and start services in the order below.

## 4. Cutover order

1. Base: sshd, tailscale, firewall, nix GC. Verify SSH and tailscale.
2. State: redis, then databases (native modules or the existing container
   stacks).
3. App services: 9router, hermes-gateway, paseo, portfolio-api, plus the
   tailscale funnel for `/homelab-status`, then powertop-tune.
4. Containers: wordcraft (2 services), vaultwarden, adguardhome,
   nginx-proxy-manager, kanaos, homelab-fetch/shell, then the Dokploy-managed
   apps. Move one stack at a time and test through the proxy.
5. Monitoring: prometheus/grafana/node-exporter/cadvisor (containers or the
   NixOS modules).
6. DNS: AdGuard Home or dnsmasq, never both on `:53`. Keep the resolver
   pointing at whatever actually answers.
7. Only stop the old services after the new ones pass their checks.

## 5. Service map

| Current | NixOS |
| --- | --- |
| `init/*.openrc` (9router, hermes-gateway, paseo, portfolio-api, powertop-tune) | `systemd.services.*` in `nixos/modules/apps.nix` |
| docker compose (`monitoring/`) | `virtualisation.docker` + a compose systemd unit, or `services.prometheus` / `services.grafana` |
| podman `podman-*.yml` | Docker compose (recommended) or `services.podman` |
| Dokploy apps | retire Dokploy; declare apps or keep compose units |
| apk packages | nixpkgs via the flake |
| crontab | systemd timers |
| apk tailscale | `services.tailscale` |
| dnsmasq | `services.dnsmasq` (only one listener on `:53`) |
| redis | `services.redis` |
| `/usr/local/bin/powertop-tune.sh` | `environment.usrlocalBin` + oneshot service |

## 6. Gotchas

- Docker-published ports bypass the NixOS firewall. Bind to
  `192.168.0.240` or front everything with NPM/Traefik; do not expose
  databases or the Docker socket.
- 9router self-updates inside `~/.npm-global`. Pin it, or move it to a
  `buildNpmPackage`, otherwise the host config is not reproducible.
- hermes/paseo may rely on venvs or PATH from the old Nix profile. Check
  `systemctl status` and logs on first switch; the units here run as
  `tomori` with absolute paths.
- Secrets stay out of the repo. Copy `.env` files to the new host with
  `600` permissions; move to agenix/sops later if you want them in git.
- `/mnt/backup` is 17.7G and 70% full - do not use it as the backup target.
- Rollback: GRUB -> previous generation, or live USB + `nixos-enter`.
  Keep the old bootloader/entries until you have run for a while.