# My Homelab

This repository contains the GitOps configuration for my personal homeserver.
It started as a hobby project, and I now use it for development too. I also use
it as a semi staging box: I try changes here first, then carry the ones that
work over to deployment. It still runs services for fun and personal
convenience (media, passwords, network tools). It is not a production
environment.

I don't aim for perfection here (seriously). Things will change often as I experiment and
figure out better ways to manage this. This repo works both as
documentation for myself and as something others can look at to learn from. If you
find something useful, feel free to use it in your own projects.

Feel free to explore and see how everything is set up. If you have any
questions or suggestions, you can reach out to me on GitHub (w0pal). If I can help you with something, I
will be happy to do so.
---

## Installed Apps

### Podman Containers
The following podman containers are running on takamatsu, confirmed by the latest
inventory snapshot from `scripts/sync-homelab.sh`:

- **adguard** — network-wide ad blocking (`podman-adguard.yml`)
- **fetch** — system info collector (`podman-fetch.yml`)
- **kanaos** — lightweight web interface (`podman-kanaos.yml`)
- **nginx-proxy-manager** — reverse proxy and Let's Encrypt manager (`podman-npm.yml`)
- **shell** — administrative console (`podman-shell.yml`)
- **vaultwarden** — Bitwarden-compatible server (`podman-vaultwarden.yml`)
- **wordcraft** — static site server (`podman-wordcraft.yml`)

### OpenRC Services
The following OpenRC services are enabled by default:

- **9router** — network routing and DNS
- **cgroups** — cgroup management
- **crond** — task scheduling
- **dnsmasq** — DNS and DHCP server
- **docker** — container runtime
- **hermes-gateway** — Hermes API gateway
- **local** — local utilities
- **mdadm** — RAID disk management
- **nix-daemon** — Nix store daemon
- **ntpd** — time synchronization
- **paseo** — workflow advisor
- **portfolio-api** — portfolio backend API

### Custom Init
The following services start via custom init scripts (also listed as OpenRC services):

- **9router**
- **hermes-gateway**
- **paseo**
- **portfolio-api**

## Current Runtime

- **Host**: HP EliteDesk 800 G3 DM 35W
- **Architecture**: x86_64
- **OS**: Alpine Linux 3.24.4
- **Unmanaged containers**: 0 (fingerprint: 01ba4719c80b6fe9)

## Network Architecture

- dnsmasq provides DNS and DHCP within the local network
- Hermes gateway handles internal messaging
- 9router manages routing and DNS forwarding
- Shared web network for Nginx Proxy Manager and Vaultwarden
- External networks configured for individual compose projects

## Service Details

Each service has its own compose configuration under `podman/`. The table below
lists the file, service name, and primary purpose:

| File | Service | Purpose |
|------|---------|---------|
| `podman/podman-adguard.yml` | adguard home | network-wide ad blocking |
| `podman/podman-fetch.yml` | homelab fetch | system info collector |
| `podman/podman-kanaos.yml` | kanaos | lightweight web interface |
| `podman/podman-npm.yml` | nginx-proxy-manager | reverse proxy and Let's Encrypt manager |
| `podman/podman-shell.yml` | homelab shell | administrative console |
| `podman/podman-vaultwarden.yml` | vaultwarden | Bitwarden-compatible server |
| `podman/podman-wordcraft.yml` | wordcraft web | static site server |

OpenRC services are managed via `rc-update` and started at default runlevel.

## Configuration Files

Configuration for each service lives in `podman/` as individual compose files:

| File | Service |
|------|---------|
| `podman/podman-adguard.yml` | Adguard Home |
| `podman/podman-fetch.yml` | Homelab Fetch |
| `podman/podman-kanaos.yml` | Kanaos |
| `podman/podman-npm.yml` | Nginx Proxy Manager |
| `podman/podman-shell.yml` | Homelab Shell |
| `podman/podman-vaultwarden.yml` | Vaultwarden |
| `podman/podman-wordcraft.yml` | Wordcraft Web |

Each compose file defines its own network, environment variables, volumes, and restart policy. See the individual files for details.

### Quick Start

### Prerequisites

- Podman and podman-compose
- Tailscale (for remote HTTPS)
- A domain or Tailscale MagicDNS name
---
## Automation

Automation notes live in `docs/`, one file per topic:

- [Automation overview](docs/automation.md), weekly image refresh, Podman boot recovery, and links to the rest.
- [Bot](docs/bot.md), Renovate dependency updates.
- [Issues](docs/issues.md), known behavior that looks like a bug and where to check real failures.
- [Auto commit](docs/auto-commit.md), the Hermes GitOps cron and the Paseo repo monitor.
---

## Secrets Management

**Never commit secrets to this repo!**

The AI GitOps cron uses the Git credentials already configured on `takamatsu`. No custom secret is required.

Template files (`.env.example`) show required variables for local deployment.
---
## Acknowledgments

- [walkxcode/dashboard-icons](https://github.com/walkxcode/dashboard-icons) for service icons
- [Renovate](https://github.com/renovatebot/renovate) for automated dependency updates
- [renovate[bot]](https://github.com/apps/renovate) for automated dependency updates
- The self-hosted community for inspiration
---
*Purely a hobby. Not production. Just fun.*