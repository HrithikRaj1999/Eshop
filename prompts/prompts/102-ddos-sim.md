# 102 — DDoS Simulation

Read AGENTS.md first and follow strictly.

## Feature
Verify multi-layer defence: Cloudflare edge + gateway Redis rate-limit + Supabase RLS.

## Sub-Feature / Component
`hey` / `wrk` burst from single IP and distributed IPs; observe Cloudflare WAF + Gateway 429s.

## Pre-requisites
- Completed: 13, 100

## Implementation Steps
1. Single-IP burst:
   ```sh
   hey -z 60s -c 200 -q 100 https://api.<domain>/products
   ```
   Expect: most requests rate-limited (429) by Gateway Redis sliding window after first 1000/min.
2. Distributed: spin up 5 cheap VMs (or use k6 cloud) to simulate multi-IP.
   - Cloudflare WAF rules should absorb most.
3. Credential-stuffing simulation:
   - 1000 POST /auth/sign-in attempts with random credentials → Supabase Auth rate-limits.
4. SQL injection probe:
   - Common payloads against query params → WAF blocks at edge, gateway also rejects via parameterised queries (defence-in-depth).
5. Verify nothing critical degraded: logged-in user requests still succeed.

## Files to Create / Modify
- `tests/chaos/ddos-sim.sh`
- `tests/chaos/ddos-results.md` (template for observations)

## Testing
- **Manual**: run during off-hours against staging.

## Done When
- [ ] Single IP burst → 429 after threshold.
- [ ] WAF rules log blocks in Cloudflare dashboard.
- [ ] Logged-in requests unaffected.
- [ ] No 5xx on healthy paths during attack.
- [ ] Audit log captures none of the attack noise (verifies fewer false events).
