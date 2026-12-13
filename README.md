# NodX Colo Operator Pilot

> **A 50-rack colocation monitoring reference deployment — config, dashboards and sample data.**

This repository is the **deployment configuration** for a NodX pilot: the compose file, agent config,
alert rules, dashboards and 50-rack sample data. It is not the product source — the services it starts
run **prebuilt NodX images** (`nodx-ops/core-api`, `nodx-ops/ingestion`, `nodx-ops/ui`,
`nodx-ops/agent`), so you need access to those.

Device access — Dell/HPE/Supermicro BMCs over **Redfish**, APC/Eaton/Vertiv PDUs over **SNMP**, and
environmental sensors over **MQTT** — is configured on the **hub** (`core-api`), not in this bundle. The
agent ships the local-host telemetry it collects to the hub. Alert rules and four dashboards are
included as starting points.

## Before you start

| Requirement | Minimum |
| --- | --- |
| Docker | 24.x |
| Docker Compose | v2.x (plugin) |
| RAM | 4 GB available |
| CPU | 2 cores |
| Disk | 10 GB free |
| Ports | 3000, 3001, 5432, 6379 free |
| Access | the `nodx-ops/*` images above |

Linux, macOS, or Windows with WSL2.

## Quick start

```bash
# 1. Clone
git clone https://github.com/nodx-ops/pilot-colo-operator.git
cd pilot-colo-operator

# 2. Create .env and set real values (template: .env.example)
#    POSTGRES_PASSWORD, AUTH_JWT_SECRET, ADMIN_PASSWORD, AGENT_SECRET
#    The stack has no fallbacks: it refuses to start until all four are set.
cp .env.example .env   # then edit it

# 3. Start the stack: Postgres, Redis, API, ingestion, UI, agent
docker compose up -d

# 4. Open the NodX UI
open http://localhost:3000
```

Load the sample data (dry run first):

```bash
docker compose exec api nodx import --dry-run import/sample-racks.csv
# review the output, then:
docker compose exec api nodx import import/sample-racks.csv
```

### Set the admin password

The stack has no default admin account: `ADMIN_PASSWORD` is required and
`docker compose up` fails until it is set in `.env`. The admin email is
`admin@nodx-ops.com`.

### Dashboards

`dashboards/*.json` are **Grafana** dashboards and they query a `Prometheus` datasource. This compose
stack does **not** start Grafana or Prometheus — point your own Grafana, and a Prometheus scraping the
stack, at them, or read the JSON as reference queries. `DEPLOY.md` has the full walkthrough.

## What's included

| File | Purpose |
| --- | --- |
| `docker-compose.yml` | Local NodX stack (Postgres, Redis, API, ingestion, UI, agent) |
| `nodx-agent.yaml` | Agent config (flat `key: value`; local hardware collection) |
| `dashboards/*.json` | 4 Grafana dashboards (fleet, rack, capacity, sustainability) |
| `alert-rules/*.yaml` | Prometheus-format alert rules (`threshold-critical`, `anomaly-detection`) |
| `import/sample-racks.csv` | 50-rack sample data for instant dashboards |
| `import/netbox-export.json` | NetBox → NodX import example |
| `DEPLOY.md` | Detailed deployment guide |

## For your real gear

Device access is the **hub's** job, not the agent's. Set the per-host target
lists on `core-api` (`REDFISH_ENDPOINTS`, `SNMP_TARGETS`) and the collector
services discover and poll the BMCs, PDUs and sensors from there.

The agent only collects the local host's hardware. Its `nodx-agent.yaml` is a
**flat** file (no nested sections, no `${VAR}` interpolation) — fill the
human-claimed identity values and restart it:

```bash
# edit nodx-agent.yaml: agent_id, agent_auth_token, datacenter_id
docker compose restart agent
```

## Pilot → Production

Same configs, same agent, same dashboards. Pilot → production is a scale change, not a rewrite.

## Support

- Deployment guide: [`DEPLOY.md`](./DEPLOY.md)
- Issues: [GitHub Issues](https://github.com/nodx-ops/pilot-colo-operator/issues)
- Contact: https://nodx-ops.com/contact/

## License

Apache 2.0 — see [`LICENSE`](./LICENSE).
