#!/bin/sh
# powertop-tune.sh - apply low-power tunings on hosts where
# "powertop --auto-tune" cannot run (no battery-only discharge measurements).
#
# Run as root:
#   doas /usr/local/bin/powertop-tune.sh
#
# What it does:
#   - CPU governor -> powersave, EPP -> balance_power
#   - keeps turbo/max_perf at the full performance envelope
#   - SATA ALPM -> med_power_with_dipm where supported
#
# What it deliberately does NOT do:
#   - write PCIe ASPM at runtime: this kernel only has
#     CONFIG_PCIEASPM_DEFAULT, so the policy write is rejected. If your
#     kernel/platform supports it, set pcie_aspm.policy=powersave on the
#     kernel command line and reboot; verify with lspci -vv. Do not use
#     pcie_aspm=force unless ASPM is disabled in firmware and you accept
#     the risk.
#   - spin down disks (separate hdparm/udev decision)
#   - cap turbo/frequency (see the optional block at the end)
#   - blanket USB autosuspend or wakeup disables: powertop would set those,
#     but auto-tune needs battery-only measurements here, and blanket
#     autosuspend can suspend input devices.
#
# Backups: /root/powertop-backup-<timestamp>/

set -u

if [ "$(id -u)" -ne 0 ]; then
	echo "run me as root" >&2
	exit 1
fi

BK="/root/powertop-backup-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK" || exit 1

save() {
	label=$1
	shift
	{
		echo "# $label"
		echo "# date: $(date)"
		for pattern in "$@"; do
			for f in $pattern; do
				[ -e "$f" ] || continue
				printf '%s = %s\n' "$f" "$(cat "$f" 2>/dev/null)"
			done
		done
	} > "$BK/$label.txt" 2>/dev/null || true
}

save cpu_governor '/sys/devices/system/cpu/cpu*/cpufreq/scaling_governor'
save cpu_epp '/sys/devices/system/cpu/cpu*/cpufreq/energy_performance_preference'
save sata_alpm '/sys/class/scsi_host/host*/link_power_management_policy'
save pcie_pm '/sys/bus/pci/devices/*/power/control'
save usb_pm '/sys/bus/usb/devices/*/power/control'
echo "Backup: $BK"

# CPU: efficiency-biased, but keep the full turbo/perf envelope for load.
for f in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
	echo powersave > "$f" 2>/dev/null || true
done
for f in /sys/devices/system/cpu/cpu*/cpufreq/energy_performance_preference; do
	echo balance_power > "$f" 2>/dev/null || true
done
if [ -w /sys/devices/system/cpu/intel_pstate/no_turbo ]; then
	echo 0 > /sys/devices/system/cpu/intel_pstate/no_turbo 2>/dev/null || true
fi
if [ -w /sys/devices/system/cpu/intel_pstate/max_perf_pct ]; then
	echo 100 > /sys/devices/system/cpu/intel_pstate/max_perf_pct 2>/dev/null || true
fi

# SATA ALPM: DIPM is the low-power/low-latency choice where supported.
for f in /sys/class/scsi_host/host*/link_power_management_policy; do
	if ! echo med_power_with_dipm > "$f" 2>/dev/null; then
		echo "note: left $(basename "$(dirname "$(dirname "$f")")") at $(cat "$f" 2>/dev/null)" >&2
	fi
done

# PCIe ASPM: runtime policy writes are rejected on this kernel
# (CONFIG_PCIEASPM_DEFAULT). Leave it alone; use the kernel command line
# if the platform/kernel supports it.
echo "ASPM: policy left unchanged (runtime write rejected on this kernel)."

# powertop's auto-tune needs battery-only discharge measurements. On an
# AC-only host with no power-supply interface it exits early, so apply the
# equivalent tunings above and skip it. On a laptop that is actually running
# on battery, run it.
AC_ONLINE=0
if [ -r /sys/class/power_supply/AC/online ]; then
	AC_ONLINE=$(cat /sys/class/power_supply/AC/online 2>/dev/null || echo 0)
fi
if ls /sys/class/power_supply/BAT* >/dev/null 2>&1 && [ "$AC_ONLINE" != "1" ]; then
	powertop --auto-tune || echo "warning: powertop --auto-tune reported errors" >&2
else
	echo "powertop --auto-tune skipped: needs battery-only measurements (no battery or on AC)."
	echo "Use a wall meter for measurements, or run powertop on a battery-powered host."
fi

echo
echo "Summary:"
printf 'Governor: %s\n' "$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null)"
printf 'EPP: %s\n' "$(cat /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference 2>/dev/null)"
printf 'SATA ALPM: %s\n' "$(cat /sys/class/scsi_host/host*/link_power_management_policy 2>/dev/null | tr '\n' ' ')"
echo "Backup: $BK"
echo "Measure idle at the wall for 15+ minutes before further changes."

# Optional full-load caps (perf/watt vs throughput). Uncomment and measure:
# echo 1 > /sys/devices/system/cpu/intel_pstate/no_turbo
# echo 90 > /sys/devices/system/cpu/intel_pstate/max_perf_pct

exit 0
