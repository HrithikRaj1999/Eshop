# 100 — k6 Load Test

Read AGENTS.md first and follow strictly.

## Feature
Verify gateway + downstream services sustain 100 RPS for 5 minutes.

## Sub-Feature / Component
k6 scripts exercising critical paths (search, product detail, add-to-cart, checkout).

## Pre-requisites
- Completed: 99
- k6 installed (`brew install k6` / docker `grafana/k6`).

## Implementation Steps
1. `tests/load/k6/scenarios.js`:
   ```js
   import http from 'k6/http';
   import { sleep, check } from 'k6';
   export const options = {
     scenarios: {
       browse: { executor: 'constant-arrival-rate', rate: 100, timeUnit: '1s', duration: '5m', preAllocatedVUs: 50 }
     },
     thresholds: {
       http_req_duration: ['p(95)<500', 'p(99)<1000'],
       http_req_failed: ['rate<0.01'],
     }
   };
   export default function () {
     const r = http.get(`${__ENV.API}/products?q=shoe`);
     check(r, { 'status 200': (r) => r.status === 200 });
     sleep(0.5);
   }
   ```
2. Scenarios: browse, product-detail, full-checkout (with seeded test data).
3. Run against a freshly `make up` fleet (or local docker-compose) first — destroy after.
4. Collect output JSON; upload to Grafana k6 Cloud for visual report (free tier).

## Files to Create / Modify
- `tests/load/k6/{scenarios,checkout,browse}.js`
- `tests/load/seed.sh` (creates test products + accounts)
- `tests/load/README.md`

## Testing
- **Manual**: `k6 run -e API=https://api.staging.<domain> tests/load/k6/scenarios.js`.

## Done When
- [ ] Test runs without script errors.
- [ ] p95 < 500ms under 100 RPS.
- [ ] Error rate < 1%.
- [ ] Rate-limit kicks in at expected threshold.
- [ ] Grafana dashboards show traffic.
