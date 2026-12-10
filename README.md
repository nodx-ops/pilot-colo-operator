# NodX Colo Operator Pilot

> **A 50-rack colocation monitoring reference deployment — config, dashboards and sample data.**

This repository is the **deployment configuration** for a NodX pilot: the compose file, agent config,
alert rules, dashboards and 50-rack sample data. It is not the product source — the services it starts
run **prebuilt NodX images** (`nodx-ops/core-api`, `nodx-ops/ingestion`, `nodx-ops/ui`,
`nodx-ops/agent`), so you need access to those.

Covers: Dell/HPE/Supermicro BMCs over **Redfish** (a per-host target list), APC/Eaton/Vertiv PDUs over
**SNMP** (the `POWERNET-MIB` / `EATON-MIB` / `VERTIV-MIB` OIDs are referenced in `nodx-agent.yaml`), and
environmental sensors over **MQTT**. Alert rules and four dashboards are included as starting points.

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

# 2. Create .env and set real values (full list in DEPLOY.md)
#    POSTGRES_PASSWORD, AUTH_JWT_SECRET, ADMIN_PASSWORD, AGENT_SECRET, ...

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

The stack falls back to a default admin account when `ADMIN_PASSWORD` is unset
(`admin@nodx-ops.com` / `nodxpilot`). Set it in `.env` before exposing the stack beyond localhost.

### Dashboards

`dashboards/*.json` are **Grafana** dashboards and they query a `Prometheus` datasource. This compose
stack does **not** start Grafana or Prometheus — point your own Grafana, and a Prometheus scraping the
stack, at them, or read the JSON as reference queries. `DEPLOY.md` has the full walkthrough.

## What's included

| File | Purpose |
| --- | --- |
| `docker-compose.yml` | Local NodX stack (Postgres, Redis, API, ingestion, UI, agent) |
| `nodx-agent.yaml` | Agent config for colo gear (Redfish targets, SNMP, MQTT) |
| `dashboards/*.json` | 4 Grafana dashboards (fleet, rack, capacity, sustainability) |
| `alert-rules/*.yaml` | Prometheus-format alert rules (`threshold-critical`, `anomaly-detection`) |
| `import/sample-racks.csv` | 50-rack sample data for instant dashboards |
| `import/netbox-export.json` | NetBox → NodX import example |
| `DEPLOY.md` | Detailed deployment guide |

## For your real gear

Edit `nodx-agent.yaml`:

```yaml
redfish:
  targets:
    - host: "bmc-rack-01"
      username: "root"
      password: "${REDFISH_PASSWORD}"
snmp:
  targets:
    - host: "pdu-rack-01"
      community: "public"
      version: "2c"
mqtt:
  broker: "mqtt://sensor-gateway:1883"
```

Then restart the agent: `docker compose restart agent`

Redfish targets are per host — add one entry per BMC. Vendor sensor handling is done inside the agent
(IPMI sensor IDs differ per vendor, and Redfish member IDs are server-chosen), so you do not map sensors
here.

## Pilot → Production

Same configs, same agent, same dashboards. Pilot → production is a scale change, not a rewrite.

## Support

- Deployment guide: [`DEPLOY.md`](./DEPLOY.md)
- Issues: [GitHub Issues](https://github.com/nodx-ops/pilot-colo-operator/issues)
- Contact: https://nodx-ops.com/contact/

## License

Apache 2.0 — see [`LICENSE`](./LICENSE).
