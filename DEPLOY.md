# NodX Colo Operator Pilot — Deployment Guide

> **Target:** Local pilot evaluation in 30 minutes.
> **Production path:** Same configs, same agent, scale horizontally.

---

## Prerequisites

| Requirement | Minimum |
|-------------|---------|
| Docker | 24.x |
| Docker Compose | v2.x (plugin) |
| RAM | 4 GB available |
| CPU | 2 cores |
| Disk | 10 GB free |
| Ports | 3000, 3001, 5432, 6379 free |

**OS:** Linux, macOS, Windows (WSL2)

---

## Quick Start (5 minutes)

```bash
# 1. Clone
git clone https://github.com/nodx-ops/pilot-colo-operator.git
cd pilot-colo-operator

# 2. Create .env with real values, then start the stack
cp .env.example .env   # then edit it
docker compose up -d

# 3. Verify health
docker compose ps
# All services should show "healthy"

# 4. Open UI
open http://localhost:3000
# Login: admin@nodx-ops.com / $ADMIN_PASSWORD (from .env)

# 5. Import dashboards
# This stack ships no Grafana: import dashboards/*.json into your own
# Grafana (see Dashboards below).

# 6. Load sample data
docker compose exec api nodx import --dry-run import/sample-racks.csv
# Review output → if clean:
docker compose exec api nodx import import/sample-racks.csv

# 7. Verify data appears
# Refresh UI → Fleet Overview should show 50 racks
```

---

## Configure for Your Gear

### 1. Configure device access on the hub

BMC, PDU and sensor targets are the hub's authority, not the agent's. Set them
on `core-api` (`REDFISH_ENDPOINTS`, `SNMP_TARGETS`) — the collector services
discover and poll the devices from there. The agent does not speak Redfish,
SNMP or MQTT.

### 2. Fill in the agent's identity

`nodx-agent.yaml` is a **flat** `key: value` file (no nesting, no `${VAR}`
interpolation; an unknown key is fatal). Replace the three `REPLACE-ME`
placeholders:

```yaml
agent_id: "00000000-0000-5000-8000-000000000000" # agents.id UUID from pairing
agent_auth_token: "your-pairing-claim-token"
datacenter_id: "colo-rack-01"
```

`NODX_SERVER` and `NODX_AGENT_SECRET` are injected by `docker-compose.yml`
from `.env` and override the file.

### 3. Create `.env`

```bash
cp .env.example .env
# then set POSTGRES_PASSWORD, AUTH_JWT_SECRET, ADMIN_PASSWORD, AGENT_SECRET
```

No fallback credentials exist: the stack refuses to start until each value is
set.

### 4. Start (or restart) the agent

```bash
docker compose up -d
docker compose restart agent
```

---

## Import Your Rack Data

### From CSV (recommended)

```bash
# Dry-run first (safe preview)
docker compose exec api nodx import --dry-run your-racks.csv

# If clean:
docker compose exec api nodx import your-racks.csv
```

**CSV columns required:**
```csv
rack_id,site_id,name,u_height,power_capacity_watts,location_row,location_rack
R01,SITE-A,Rack-01,42,20000,A,01
```

### From NetBox

```bash
# Export from NetBox → JSON → Import
docker compose exec api nodx import --dry-run import/netbox-export.json
docker compose exec api nodx import import/netbox-export.json
```

---

## Dashboards

Import each JSON in `dashboards/` to Grafana:

| Dashboard | Purpose |
|-----------|---------|
| `fleet-overview.json` | Executive view: health, PUE, alerts, stranded power |
| `rack-detail.json` | Per-rack: power, thermal, inventory, alerts |
| `capacity-planning.json` | Stranded power, node-fit, headroom, forecast |
| `sustainability.json` | PUE trend, CO2e, reclaimed power, efficiency score |

**Import:** Grafana → Dashboards → Import → Upload JSON

---

## Alert Rules

`alert-rules/` holds Prometheus-format rule files. This stack does **not**
start Prometheus or load them automatically — point a Prometheus of your own
at the stack and load the rules from there.

| File | Coverage |
|------|----------|
| `threshold-critical.yaml` | Temp > 35°C, Power > 90%, Disk > 90%, UPS battery, phase imbalance |
| `anomaly-detection.yaml` | Z-score > 3σ on power, thermal, network (24 hourly baselines) |

**Test an alert:**
```bash
# Inject synthetic anomaly
docker compose exec api nodx test anomaly --rack R01 --metric temp --value 42
# Watch alert fire in UI → Alerts page
```

---

## Webhook Integration

Alerts fire → webhook. Configure in UI:

| Destination | Template |
|-------------|----------|
| Slack | `#alerts` channel, mentions on-call |
| PagerDuty | Critical → P1, Warning → P3 |
| Microsoft Teams | Channel with action buttons |
| Custom HTTP | Your ticketing system (Jira, ServiceNow) |

**HMAC verification:** Each webhook includes `X-NodX-Signature` (SHA256).

---

## Scaling to Production

| Pilot | Production |
|-------|------------|
| `docker compose` | Kubernetes (Helm chart) or VM fleet |
| Single API | API replicas + load balancer |
| Embedded Postgres | Managed Postgres (RDS, CloudSQL) |
| Embedded Redis | Redis Cluster / ElastiCache |
| Local agent | DaemonSet / systemd on each host |
| Self-signed certs | Let's Encrypt / ACME / cert-manager |

**Config unchanged.** Same `nodx-agent.yaml`, same dashboards, same alert rules.

---

## Troubleshooting

| Symptom | Check |
|---------|-------|
| Agent won't register | `docker compose logs agent` — verify `AGENT_SECRET` in `.env` matches the API's secret |
| No metrics | `docker compose logs agent` — check the agent's identity (`agent_id`, `agent_auth_token`) and the hub's Redfish/SNMP targets |
| UI blank | `docker compose logs ui` — verify `API_BASE_URL` |
| Import fails | `docker compose exec api nodx import --dry-run ...` — fix CSV/JSON |
| Alerts not firing | This stack ships no Prometheus — verify your own Prometheus is scraping the API and has the rule files loaded |

**Logs:**
```bash
docker compose logs -f api      # API + ingestion
docker compose logs -f agent    # Agent collection
docker compose logs -f ingestion # Queue processor
```

---

## Security Notes

- **Set real secrets** in `.env` — the stack has no defaults to fall back on
- **Use secrets manager** in production (Vault, AWS Secrets Manager)
- **TLS everywhere** — terminate at load balancer, mTLS between services
- **Network policies** — restrict inter-service traffic
- **Audit logs** — enable in API config

---

## Support

- **Documentation:** https://docs.nodx-ops.com
- **Issues:** https://github.com/nodx-ops/pilot-colo-operator/issues
- **Contact:** https://nodx-ops.com/contact/

---

## License

Apache 2.0 — use freely, modify, distribute.