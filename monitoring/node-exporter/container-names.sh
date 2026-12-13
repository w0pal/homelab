#!/bin/sh
# Emit a textfile metric mapping container IDs to names.
# Docker: /docker/<id>   Podman: /libpod_parent/<parent>/libpod-<id>
set -eu

OUT_DIR=${OUT_DIR:-$(dirname "$0")/textfile}
OUT="$OUT_DIR/container-names.prom"
TMP="$OUT_DIR/.container-names.prom.tmp"
mkdir -p "$OUT_DIR"

{
	echo '# HELP container_info Docker/Podman container ID to name mapping'
	echo '# TYPE container_info gauge'

	docker ps --no-trunc --format '{{.ID}} {{.Names}}' 2>/dev/null | while read -r id name; do
		echo "container_info{id=\"/docker/$id\", name=\"$name\"} 1"
	done

	podman ps --no-trunc --format '{{.ID}} {{.Names}}' 2>/dev/null | while read -r id name; do
		cgroup=$(find /sys/fs/cgroup/libpod_parent -mindepth 2 -maxdepth 2 -type d -name "libpod-$id" 2>/dev/null | head -n 1 || true)
		[ -n "$cgroup" ] || continue
		parent=$(basename "$(dirname "$cgroup")")
		echo "container_info{id=\"/libpod_parent/$parent/libpod-$id\", name=\"$name\"} 1"
	done
} > "$TMP"

mv "$TMP" "$OUT"
