# 13 — Gateway Rate Limiting

Read AGENTS.md first and follow strictly.

## Feature
Two-layer rate limiting: per-IP at Cloudflare edge (declarative, no Redis cost) + per-user at gateway via Redis sliding window.

## Architecture Decision
- **Per-IP rate limit**: enforced at **Cloudflare edge** via WAF rate-limit rules (10K free rules/day). Requests blocked before they reach the fleet — zero Redis quota consumed by IP-level limiting.
- **Per-user rate limit**: enforced at the **Gateway** via Redis sliding window on authenticated requests only. Much lower volume.

This split cuts Redis traffic ~90% compared to IP+user both in Redis.

## Sub-Feature / Component
Cloudflare WAF rate-limit rule (configured in prompt 04) + Gateway Redis per-user sliding window.

## Pre-requisites
- Completed: 12
- `REDIS_URL` env set.
- Cloudflare zone configured (prompt 04).

## Implementation Steps

### A. Cloudflare Edge IP Rate Limit (declarative)
1. Configure the Cloudflare rate-limit rule on `/api/*` (dashboard or `cloudflare` Terraform provider, prompt 04):
   - 1000 requests per 1 minute per IP.
   - Action: block with 429 response.
   - Bypass for `/healthz`, `/readyz`, `/metrics`.
   This is a configuration-only change — no Go code needed for IP limiting.

### B. Gateway Per-User Rate Limit (Redis)
1. `pkg/ratelimit/sliding.go`:
   - `SlidingWindow` struct holding Redis client, window duration, limit.
   - `Allow(ctx, key) (allowed bool, remaining int, retryAfter time.Duration, err error)`:
     - Pipeline `INCR rl:{key}:{minute}` + `EXPIRE rl:{key}:{minute} 60` atomically.
     - Sum two adjacent minutes for true sliding (current + previous fraction).
   - Key format: `rl:user:{userId}:{minute}` — per-user only.
2. `services/gateway/internal/middleware/ratelimit.go`:
   - `RateLimitUser(rps)` reads JWT claims from ctx → key `user:<userId>`.
   - On block: 429, headers `X-RateLimit-Limit`, `X-RateLimit-Remaining`, `Retry-After`.
   - **No `RateLimitIP` middleware** — IP limiting is at Cloudflare edge.
3. Apply middleware order: auth verify → user rate-limit → proxy.
4. Skip rate limit on `/healthz`, `/readyz`, `/metrics`.

## Files to Create / Modify
- `pkg/ratelimit/sliding.go`
- `pkg/ratelimit/sliding_test.go`
- `services/gateway/internal/middleware/ratelimit.go`
- `services/gateway/cmd/main.go` (wire up)
- Cloudflare rate-limit rule (dashboard or `cloudflare` Terraform provider — prompt 04)

## Testing
- **Unit**:
  - 101st request for same user in same minute → 429.
  - After window expires → allowed.
  - Window straddling minute boundary → counts correctly.
- **Integration**: authenticate → hammer endpoint with 150 requests in 60s → ~100 succeed, rest 429.
- **Manual**: 
  - `hey -z 30s -c 50 http://localhost:8080/products` with auth header → observe 429s after per-user limit.
  - Verify Cloudflare rate-limit rule active in Cloudflare dashboard → WAF → Rate limiting.

## Done When
- [ ] Cloudflare edge rate-limit rule created (IP-level, 1000/min).
- [ ] Per-user Redis sliding window enforced at gateway (100/min).
- [ ] Correct `Retry-After` header on 429 responses.
- [ ] No spurious blocks during normal usage.
- [ ] Redis keys auto-expire (no leak).
- [ ] No Redis-based IP rate-limit code present (IP is Cloudflare's job).
