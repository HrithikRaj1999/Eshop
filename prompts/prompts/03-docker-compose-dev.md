# 03 — Docker Compose Dev Stack

Read AGENTS.md first and follow strictly.

## Feature
Local development environment — every backing service runs offline.

## Sub-Feature / Component
`docker-compose.yml` with Postgres, Redis, RabbitMQ (management UI), Elasticsearch, Kibana, Mailhog, Jaeger (OTLP receiver).

## Pre-requisites
- Completed: 01
- Docker Desktop running.

## Implementation Steps
1. Create `infra/docker-compose.yml` with services:
   - `postgres:16-alpine` — port 5432, user `eshop`, db `eshop`, password from env, volume `pg-data`.
   - `redis:7-alpine` — port 6379, persistence enabled.
   - `rabbitmq:3-management-alpine` — ports 5672 (AMQP) + 15672 (UI), default user/pass via env.
   - `elasticsearch:8.x` — port 9200, `discovery.type=single-node`, `xpack.security.enabled=false` for dev.
   - `kibana:8.x` — port 5601, `ELASTICSEARCH_HOSTS=http://elasticsearch:9200`.
   - `mailhog/mailhog` — ports 1025 (SMTP) + 8025 (UI).
   - `jaegertracing/all-in-one:latest` — OTLP receiver on 4317, UI on 16686.
2. Add `healthcheck` for each.
3. Volumes: `pg-data`, `es-data` (named).
4. Network: bridge `eshop-dev`.
5. Add `.env.example` at root with all required dev vars.
6. Add `make dev` target → `docker compose -f infra/docker-compose.yml up -d`.
7. Add `make dev-down` → tear down.

## Files to Create / Modify
- `infra/docker-compose.yml`
- `.env.example`
- `Makefile` (extend)

## Testing
- **Manual**:
  - `make dev` → all containers Up.
  - `curl http://localhost:9200` → ES cluster info.
  - Visit `http://localhost:15672` → RabbitMQ login works (guest/guest).
  - Visit `http://localhost:5601` → Kibana loads.
  - Visit `http://localhost:8025` → Mailhog UI.
  - Visit `http://localhost:16686` → Jaeger UI.

## Done When
- [ ] All services Up in `docker ps`.
- [ ] Healthchecks pass.
- [ ] `.env.example` has every dev var with placeholder.
- [ ] `make dev-down` cleanly removes containers (volumes persist).
