# 01 — Monorepo Init

Read AGENTS.md first and follow strictly.

## Feature
Repository skeleton.

## Sub-Feature / Component
Root scaffolding: directory tree, top-level config files, Makefile, README.

## Pre-requisites
- None (this is the first prompt).
- `git`, `go 1.22+`, `node 20+`, `pnpm`, `docker`, `flyctl`, `pulumi` CLIs installed.

## Implementation Steps
1. Create top-level directories: `infra/`, `pkg/`, `services/`, `frontend/`, `prompts/`, `.github/workflows/`.
2. Add `go.work` at root for Go workspace (services + pkg).
3. Add `pnpm-workspace.yaml` for frontend + infra/pulumi.
4. Write root `Makefile` with targets: `dev` (docker-compose up), `lint`, `test`, `build`, `deploy-<svc>`, `migrate-<svc>`, `clean`.
5. Write `.gitignore` covering: `*.env.local`, `node_modules/`, `dist/`, `*.log`, `.DS_Store`, `.idea/`, `coverage/`, `*.tsbuildinfo`, `__pycache__/`, `tmp/`.
6. Write `.editorconfig`: 2 spaces for ts/tsx/json/yaml/md, tabs for go.
7. Write root `README.md` with: project description, link to `implementation_plan.md`, quickstart (clone → `make dev`), link to `prompts/`.
8. Initialise `git` repo, commit.

## Files to Create / Modify
- `go.work`
- `pnpm-workspace.yaml`
- `Makefile`
- `.gitignore`
- `.editorconfig`
- `README.md`

## Testing
- **Manual**: `make help` lists targets. `git status` clean after commit.

## Done When
- [ ] All directories created.
- [ ] `make help` works.
- [ ] `.gitignore` excludes `.env.local` and `node_modules/`.
- [ ] Initial commit lands.
