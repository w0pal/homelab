# Automation

The host runs a few unattended jobs. Each has its own note:

- [Bot](bot.md), Renovate dependency updates.
- [Auto commit](auto-commit.md), the Hermes GitOps cron and its Paseo monitor.
- [Issues](issues.md), known UI quirks and where to check when a job looks wrong.

This page covers the recurring host tasks that are not tied to those two.

## Weekly image refresh

`scripts/podman-auto-update.sh` runs `podman auto-update` every Monday at
03:00 Asia/Jakarta from root's crontab. Every compose file in `podman/`
carries the `io.containers.autoupdate=registry` label, so the refresh picks
them up.

## Weekly local cleanup

`scripts/cleanup-homelab.sh --apply` runs every Sunday at 03:00 Asia/Jakarta
from tomori's crontab. It removes the failed Nix chroot store if present,
wipes old Nix profile generations and runs `nix store gc`, removes orphaned
npm-global directories and the duplicate project-style `node_modules` tree,
and deletes images that no container references. It never removes containers.
Dry run is the default: `./scripts/cleanup-homelab.sh`.

apk cache cleaning needs root, so the script skips that step unless it is run
with `doas`.

## Pinned npm versions after a merge

`scripts/apply-npm-pins.sh` runs from root's crontab every minute. It reads the
merged `configs/npm-global/package.json` from `origin/main`, compares it with
the installed packages and installs the changed ones. If 9router changed, it
stops the OpenRC service before the install and starts it afterwards. The
script also reruns `scripts/sync-npm-global.sh` so the repo reflects the live
version.

## External storage permissions

`scripts/fix-storage-perms.sh` fixes the mount roots under `/mnt` after a disk
reformat or replacement. Run it with `doas`. It sets each mount root to the
homelab user with group write, without recursing into the data. The disks are
reachable over SFTP through symlinks in `$HOME/storage`.

## Podman boot recovery

The host uses rootful Podman on Alpine OpenRC. `scripts/podman-cgroup-boot.sh`
restores the cgroup2 mount, then `scripts/podman-boot.sh` reloads the Podman
networks and starts every container that is not already running. Compose files
in `podman/` only create containers once, during bootstrap. The generated
`bootstrap.sh` installs both scripts into `/etc/local.d` when run with
`--containers`.

## Rules and recovery

The AI GitOps cron follows [the repo rules](ai-rules.md). Service recovery
order and endpoint checks are in [troubleshooting rules](troubleshooting-rules.md).
Retired jobs are listed in [retired experiments](retired-experiments.md).
