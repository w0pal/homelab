# Monitoring stack

The live monitoring stack runs as Docker Swarm services under Dokploy on the
`dokploy-network` (Grafana on host port 3100, Prometheus, node-exporter and
cadvisor). This directory is the tracked source/compose for that stack. It is
not started by `bootstrap.sh`, which manages the Podman services in `podman/`;
do not run it alongside the live Swarm stack without changing ports/network.

Contents:

- `docker-compose.yml` - Prometheus, Grafana, node-exporter and cadvisor.
- `prometheus/prometheus.yml` - scrapes Prometheus, cadvisor and node-exporter.
- `grafana/provisioning/` - provisioning and the Homelab Overview dashboard.
- `node-exporter/container-names.sh` - writes container ID/name mappings for
  the node-exporter textfile collector. Default output is
  `node-exporter/textfile/container-names.prom`; override with `OUT_DIR=...`.

Standalone run (reproduction only):

```sh
cd monitoring
cp .env.example .env      # set a strong Grafana password
docker compose up -d      # or: podman-compose up -d
```

The node-exporter textfile writer defaults to the repository-local
`node-exporter/textfile` directory. If you use this copy with the live cron,
either run it with `OUT_DIR` pointing at the live textfile directory or update
the cron entry to use this script.
