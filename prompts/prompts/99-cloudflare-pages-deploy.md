# 99 — Cloudflare Pages Deploy

Read AGENTS.md first and follow strictly.

## Feature
Production frontend deployed to Cloudflare Pages.

## Sub-Feature / Component
Wrangler config; custom domain; preview deployments on PR; production deploy on main.

## Pre-requisites
- Completed: 80–98, 04 (Cloudflare provisioned)

## Implementation Steps
1. Build setup:
   - `pnpm build` outputs to `frontend/dist/`.
   - Vite env vars baked at build time (use `VITE_*` prefix).
2. `frontend/wrangler.toml`:
   - `name = "eshop"`, `pages_build_output_dir = "dist"`.
3. GitHub Actions in `deploy.yml`:
   - On main: build → `wrangler pages deploy frontend/dist --project-name eshop --branch main`.
   - On PR: preview deploy with auto-comment URL.
4. Cloudflare dashboard: bind custom domain (`<domain>` + `www.<domain>`).
5. Set env vars in Cloudflare Pages project settings: `VITE_API_BASE_URL=https://api.<domain>`, `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`, `VITE_RAZORPAY_KEY_ID`.
6. CSP header via Pages Functions middleware (see AGENTS.md security guidance) — strict CSP with nonces, no `unsafe-inline` scripts.
7. Caching: HTML no-cache, assets long-cache (Vite hashes filenames).

## Files to Create / Modify
- `frontend/wrangler.toml`
- `.github/workflows/deploy.yml`
- `frontend/functions/_middleware.ts` (CSP + security headers)

## Testing
- **Manual**:
  - PR → preview URL works.
  - Merge → production deploy.
  - Custom domain resolves.
  - Lighthouse: LCP < 2.5s, CLS < 0.1, no console errors.
  - CSP header present (`curl -I`).

## Done When
- [ ] Production URL live.
- [ ] PR previews work.
- [ ] Custom domain bound.
- [ ] CSP enforced.
- [ ] Lighthouse passes CWV targets.
- [ ] No secrets in built bundle (check `dist/` for service-role key).
