# 04 — Pulumi Managed-Services IaC

Read AGENTS.md first and follow strictly.

## Feature
Infrastructure-as-Code for every cloud-managed service. Elasticsearch is self-hosted on Fly (not a managed service) — excluded from Pulumi.

## Sub-Feature / Component
Pulumi TypeScript stack that provisions: Cloudflare DNS records, Cloudflare R2 bucket, Cloudflare WAF rules, Cloudflare Rate-Limit rule on `/api/*` (IP-level, 1000/min), Supabase project reference (read-only data source — project itself created via Supabase dashboard), Upstash Redis DB ref, Resend domain + sender identity, CloudAMQP instance ref.

## Pre-requisites
- Completed: 01
- Accounts created: Cloudflare, Supabase, Upstash, Resend, CloudAMQP, Fly.io.
- API tokens stored in `pulumi config set --secret <key>`.

## Implementation Steps
1. `cd infra/pulumi && pulumi new typescript --force`.
2. Install providers: `@pulumi/cloudflare`, `@pulumi/pulumi`. Use REST-based providers for Supabase/Upstash/Resend/CloudAMQP (no official Pulumi providers — use `@pulumi/http` or `Command` resource to call APIs).
3. Create `index.ts` with resources:
   - Cloudflare zone lookup by domain.
   - DNS records: `api.<domain>` CNAME → gateway Fly.io URL, `<domain>` + `www` → Pages.
   - Cloudflare R2 bucket `eshop-products`.
   - Cloudflare WAF rules (managed ruleset enabled).
   - **Cloudflare Rate-Limit rule on `/api/*`**: 1000 requests per 1 minute per IP, action block, bypass `/healthz` `/readyz` `/metrics`. This is the primary IP-level rate limit (prompt 13).
4. **Explicitly excluded from Pulumi**:
   - Elasticsearch + Kibana → self-hosted on Fly.io (prompt 29). No managed ES service to provision.
5. Export outputs: `r2BucketName`, `r2AccessKeyId`, `r2SecretAccessKey`, `apiDomain`, `cdnDomain`.
6. Stack file: `Pulumi.dev.yaml`, `Pulumi.prod.yaml`.
7. Document `pulumi up` workflow in `infra/pulumi/README.md`.

## Files to Create / Modify
- `infra/pulumi/Pulumi.yaml`
- `infra/pulumi/Pulumi.{dev,prod}.yaml`
- `infra/pulumi/index.ts`
- `infra/pulumi/package.json`
- `infra/pulumi/README.md`

## Testing
- **Manual**:
  - `pulumi preview` → no errors.
  - `pulumi up` (dev stack) → resources created.
  - DNS `dig api.<domain>` → resolves.
  - R2 bucket visible in Cloudflare dashboard.
  - Cloudflare rate-limit rule visible in WAF → Rate limiting.

## Done When
- [ ] `pulumi preview` runs clean.
- [ ] Dev stack applied; outputs visible.
- [ ] WAF + rate-limit rules confirmed in Cloudflare UI.
- [ ] Secrets stored via `pulumi config set --secret`, never in code.
- [ ] No Elastic Cloud or managed ES configuration in Pulumi stack.
