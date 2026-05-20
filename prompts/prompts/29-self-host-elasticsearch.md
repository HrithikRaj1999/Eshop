# 29 — Self-Host Elasticsearch on Fly.io

Read AGENTS.md first and follow strictly.

## Feature
Self-host Elasticsearch + Kibana on Fly.io as a 10th always-on machine (~512MB RAM), replacing Elastic Cloud. Elastic Cloud killed its always-free tier in 2024 (now 14-day trial only). Self-hosting on Fly costs $0 under the Hobby plan and teaches real container orchestration.

## Why Not Elastic Cloud
- Elastic Cloud free tier: dead (14-day trial, then $16+/mo).
- Self-host ES on Fly: $0 under Hobby plan, real Docker experience, full control.
- 512MB RAM is enough for learning-scale indexing (product catalog + audit events).

## Sub-Feature / Component
Docker multi-stage build for ES 8.x + Kibana; Fly.io deployment with persistent volume; Go client config pointing at self-hosted endpoint; health check integration.

## Pre-requisites
- Completed: 23 (Catalog CRUD — products exist to index)
- Fly.io Hobby plan active (billing enabled)

## Implementation Steps

### A. Dockerfile
1. Create `services/elasticsearch/Dockerfile`:
   - Base: `docker.elastic.co/elasticsearch/elasticsearch:8.17.0`
   - Set `discovery.type=single-node`, `xpack.security.enabled=false` (internal network only — Fly private network isolates it).
   - **Critical for 512MB machine**: set `ES_JAVA_OPTS=-Xms256m -Xmx256m`. ES defaults to ~50% of container RAM for heap and auto-detects host RAM; without an explicit cap it OOM-kills on a 512MB Fly machine. Leaves ~256MB for off-heap + OS.
   - Bind to `0.0.0.0:9200`.
   - Health check: `curl -f http://localhost:9200/_cluster/health || exit 1`.
2. Create `services/kibana/Dockerfile` (or bundle in same image):
   - Alternatively, use the official `docker.elastic.co/kibana/kibana:8.17.0` image with `ELASTICSEARCH_HOSTS=http://es.internal:9200`.
   - For simplicity, deploy Kibana as part of the ES Fly app using a multi-process setup, or deploy it as a separate small Fly machine.

### B. Fly.io Config
3. `services/elasticsearch/fly.toml`:
   ```toml
   app = "eshop-es"
   primary_region = "bom"  # Mumbai — same region as other services

   [build]
     image = "docker.elastic.co/elasticsearch/elasticsearch:8.17.0"

   [env]
     "discovery.type" = "single-node"
     "xpack.security.enabled" = "false"
     ES_JAVA_OPTS = "-Xms256m -Xmx256m"

   [[vm]]
     memory = "512mb"
     cpu_kind = "shared"
     cpus = 1

   [mounts]
     source = "es_data"
     destination = "/usr/share/elasticsearch/data"

   [[services]]
     internal_port = 9200
     protocol = "tcp"

     [[services.ports]]
       port = 9200

     [[services.tcp_checks]]
       interval = "15s"
       timeout = "5s"
   ```
4. Create persistent volume: `flyctl volumes create es_data --size 10 --region bom -a eshop-es`.
5. Deploy: `flyctl deploy -a eshop-es`.

### C. Go Client Configuration
6. `pkg/config/config.go`: add `ELASTICSEARCH_URL` env (default `http://eshop-es.internal:9200` — Fly.io internal networking via `.internal` DNS).
7. `services/catalog/internal/search/mapping.go` (from prompt 24): connect to `config.ELASTICSEARCH_URL` instead of Elastic Cloud endpoint.
8. `services/audit/internal/repository/es.go` (from prompt 63): same — connect to self-hosted ES.

### D. Kibana (Optional — for visual inspection)
9. `services/kibana/fly.toml`: separate Fly app `eshop-kibana`, 256MB, pointing `ELASTICSEARCH_HOSTS=http://eshop-es.internal:9200`.
10. Expose Kibana via a Cloudflare DNS record (`kibana.yourdomain.com` → `eshop-kibana.fly.dev`) with Cloudflare Access / IP whitelist for security (no auth on ES itself means Kibana must be protected at edge).

## Files to Create / Modify
- `services/elasticsearch/Dockerfile` (NEW)
- `services/elasticsearch/fly.toml` (NEW)
- `services/kibana/Dockerfile` (NEW — optional)
- `services/kibana/fly.toml` (NEW — optional)
- `pkg/config/config.go` (add `ELASTICSEARCH_URL`)
- `infra/docker-compose.yml` (local ES + Kibana services already present from prompt 03 — verify)
- `services/catalog/internal/search/mapping.go` (update ES client init)
- `services/audit/internal/repository/es.go` (update ES client init)

## Testing
- **Deploy**: `flyctl deploy -a eshop-es` → `flyctl status -a eshop-es` shows running machine.
- **Health**: `flyctl ssh console -a eshop-es -C "curl -s http://localhost:9200/_cluster/health"` → green status.
- **Internal networking**: from any other Fly app: `curl -s http://eshop-es.internal:9200/` → ES version JSON.
- **Index**: run Catalog backfill (from prompt 24) → products appear in ES.
- **Kibana**: open `https://kibana.yourdomain.com` → Dev Tools → `GET products/_search` → returns indexed products.

## Done When
- [ ] Elasticsearch 8.x running on Fly.io, always-on, 512MB.
- [ ] Persistent volume attached; data survives restarts.
- [ ] Reachable from other Fly apps via `eshop-es.internal:9200`.
- [ ] Go services (Catalog, Audit) connect to self-hosted ES.
- [ ] No Elastic Cloud credentials or client config remaining in any service.
- [ ] Kibana accessible (with IP whitelist) for manual index inspection.
- [ ] Local `docker-compose up` still boots ES + Kibana for offline dev.
