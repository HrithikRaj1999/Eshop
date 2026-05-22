# 29 — Self-Host Elasticsearch on the `search` Box

Read AGENTS.md first and follow strictly.

## Feature
Run Elasticsearch + Kibana as containers on the dedicated `search` Hetzner box (`cax21`, 8GB, private IP `10.0.1.19`), replacing Elastic Cloud. Elastic Cloud killed its always-free tier in 2024 (14-day trial only). Self-hosting costs $0 (rides on the fleet) and teaches real container orchestration.

## Why Not Elastic Cloud
- Elastic Cloud free tier: dead (14-day trial, then $16+/mo).
- Self-host on the `search` box: $0, real Docker experience, full control.
- The `cax21` 8GB box comfortably fits ES (1GB heap, ~1.5–2GB RSS) + Kibana (~0.5GB).

## Sub-Feature / Component
ES 8.x + Kibana containers started by cloud-init on the `search` box (`infra/terraform/cloud-init/search.sh.tftpl`, already scaffolded); Go client config pointing at the private ES endpoint; same containers in local `docker-compose.yml` for offline dev.

## Pre-requisites
- Completed: 23 (Catalog CRUD — products exist to index)
- Fleet provisioned (`infra/terraform`, `make up`); the `search` box is reachable on the private network.

## Implementation Steps

### A. Provisioning (already in cloud-init)
1. `infra/terraform/cloud-init/search.sh.tftpl` already:
   - sets `vm.max_map_count=262144` (ES requirement),
   - runs `docker.elastic.co/elasticsearch/elasticsearch:8.13.4` with `discovery.type=single-node`, `xpack.security.enabled=false` (private network only), `ES_JAVA_OPTS=-Xms1g -Xmx1g`,
   - runs Kibana pointed at `http://elasticsearch:9200`.
2. Verify after `make up`: ES answers on `10.0.1.19:9200` from peer boxes.
3. Persistence: data lives on the box's disk. **It is intentionally lost on `terraform destroy`** — the ES index rebuilds from Postgres via the Catalog backfill (prompt 24). No persistent volume needed for a learning stack.

### B. Go Client Configuration
4. `pkg/config/config.go`: add `ELASTICSEARCH_URL` (default `http://10.0.1.19:9200`; cloud-init injects this into each app box's `/opt/eshop/.env`).
5. `services/catalog/internal/search/mapping.go` (from prompt 24): connect to `config.ELASTICSEARCH_URL`.
6. `services/audit/internal/repository/es.go` (from prompt 63): same.

### C. Kibana (visual inspection)
7. Kibana runs on `10.0.1.19:5601`. **Never exposed publicly.** Reach it via an SSH tunnel through the gateway:
   ```bash
   ssh -L 5601:10.0.1.19:5601 -J root@<gateway-ip> root@10.0.1.19
   # then open http://localhost:5601
   ```

## Files to Create / Modify
- `infra/terraform/cloud-init/search.sh.tftpl` (scaffolded — verify versions/heap)
- `pkg/config/config.go` (add `ELASTICSEARCH_URL`)
- `infra/docker-compose.yml` (local ES + Kibana for offline dev — verify present)
- `services/catalog/internal/search/mapping.go` (update ES client init)
- `services/audit/internal/repository/es.go` (update ES client init)

## Testing
- **Health**: `ssh -J root@<gateway-ip> root@10.0.1.19 'curl -s localhost:9200/_cluster/health'` → green/yellow.
- **Private networking**: from an app box: `curl -s http://10.0.1.19:9200/` → ES version JSON.
- **Index**: run Catalog backfill (prompt 24) → products appear in ES.
- **Kibana**: via SSH tunnel → Dev Tools → `GET products-v1/_search` → indexed products.

## Done When
- [ ] Elasticsearch 8.x running on the `search` box, reachable at `10.0.1.19:9200` over the private network.
- [ ] Go services (Catalog, Audit) connect via `ELASTICSEARCH_URL`.
- [ ] ES index rebuilds from Postgres after a `destroy`/`up` cycle (no persistent volume relied upon).
- [ ] Kibana reachable only via SSH tunnel (never public).
- [ ] No Elastic Cloud or Fly.io references remain.
- [ ] Local `docker-compose up` still boots ES + Kibana for offline dev.
