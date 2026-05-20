# 06 — GitHub Actions CI/CD

Read AGENTS.md first and follow strictly.

## Feature
Continuous integration on pull requests + continuous deploy on main.

## Sub-Feature / Component
Two workflows: `ci.yml` (lint + test on every PR + push), `deploy.yml` (flyctl deploy per service on main).

## Pre-requisites
- Completed: 01, 02
- GitHub repo created.
- Secrets stored in repo settings: `FLY_API_TOKEN`, `SUPABASE_DB_URL` (for migration check), `PULUMI_ACCESS_TOKEN`.

## Implementation Steps
1. `.github/workflows/ci.yml`:
   - Trigger: `pull_request`, `push` (any branch).
   - Jobs: `go-lint` (golangci-lint), `go-test` (with services: postgres, redis, rabbitmq), `frontend-lint`, `frontend-test`, `frontend-typecheck`.
   - Matrix on `go-test` for each service in `services/`.
   - Cache go modules + pnpm store.
2. `.github/workflows/deploy.yml`:
   - Trigger: `push` to `main`.
   - Detect changed paths (`dorny/paths-filter@v3`).
   - Job per changed service: `flyctl deploy -a eshop-<svc> --remote-only`.
   - Frontend changes: build + `wrangler pages deploy`.
   - Skip if no relevant changes.
3. Add status badges to root README.

## Files to Create / Modify
- `.github/workflows/ci.yml`
- `.github/workflows/deploy.yml`
- `README.md` (badges)

## Testing
- **Manual**:
  - Open dummy PR → CI runs and passes (or fails on real issues).
  - Merge to main → deploy workflow triggers and deploys only changed services.

## Done When
- [ ] CI runs on PR open.
- [ ] CI passes on a clean branch.
- [ ] Deploy only triggers for changed services.
- [ ] Secrets never logged in CI output.
