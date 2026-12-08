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