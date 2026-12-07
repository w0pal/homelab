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

The setup includes a mix of media services, personal productivity tools, and
infrastructure components. Some are for fun, some are for convenience, and
others are just experiments. Nothing here is production grade. It is my weekend
project.

Feel free to explore and see how everything is set up. If you have any
questions or suggestions, you can reach out to me on GitHub (w0pal). If I can help you with something, I
will be happy to do so.

---

## Installed Apps
The following services are installed and running on takamatsu, as confirmed by the latest inventory snapshot from `scripts/sync-homelab.sh`:

### Podman Containers
- **adguardhome** — network-wide ad blocking (podman-adguard.yml)
- **homelab-fetch** — system info collector (podman-fetch.yml)
- **kanaos** — lightweight web interface (podman-kanaos.yml)
- **nginx-proxy-manager** — reverse proxy and Let's Encrypt manager (podman-npm.yml)
- **homelab-shell** — administrative console (podman-shell.yml)
- **vaultwarden** — Bitwarden-compatible server (podman-vaultwarden.yml)
- **wordcraft-web** — static site server (podman-wordcraft.yml)

### OpenRC Services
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
- **redis** — in-memory data store
- **sshd** — remote shell
- **tailscale** — VPN overlay network

### Custom Init
- **9router**, **hermes-gateway**, **paseo**, **portfolio-api**

### Current Runtime
- **Host**: HP EliteDesk 800 G3 DM 35W
- **Architecture**: x86_64
- **OS**: Alpine Linux 3.24.4
- **Unmanaged containers**: 0 (fingerprint: 01ba4719c80b6fe9)

### Network Architecture
- Tailscale VPN for remote HTTPS access
- dnsmasq provides DNS and DHCP within the local network
- Hermes gateway handles internal messaging
- 9router manages routing and DNS forwarding
- Shared web network for Nginx Proxy Manager and Vaultwarden
- External networks configured for individual compose projects

### Configuration Files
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

### Deploy All Services

If you are using an AI to clone or troubleshoot this host, read
`docs/ai-rules.md` first. `AGENTS.md` has the install flow for another machine.
Private work or professional projects must never
enter this repo, the inventory, bootstrap, or commit messages.

```bash
# Clone this repo
git clone https://github.com/w0pal/homelab.git
cd homelab

# Apply host config from a fresh clone
sudo ./bootstrap.sh --apply

# Optional: install packages and start active compose services
sudo ./bootstrap.sh --apply --packages --containers
```

### Pinned CLI tools (Nix)

A flake pins userland tools such as btop, eza, fd, ripgrep, yazi, PHP, Go, Claude Code, Codex, Paseo and 9router. `bootstrap.sh --apply --packages` installs the profile, so no manual `npm install -g` is needed for those CLIs. apk still owns the base system, init and services. See `docs/nix.md`.

### Individual Service Commands

Every project lives in its own file under `podman/`. Run one with
`podman-compose -f`, or bring the existing containers back with the boot script.
Set `COMPOSE_PROJECT_NAME` so the project name matches what `bootstrap.sh` used.

```bash
export COMPOSE_PROJECT_NAME="$USER"

# Start the containers that already exist, same as boot
sudo ./scripts/podman-boot.sh

# Image refresh (weekly, Podman auto-update)
sudo $HOME/homelab/scripts/podman-auto-update.sh
```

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