# 90 — Merchant Dashboard

Read AGENTS.md first and follow strictly.

## Feature
Merchant landing — KPI cards + recent orders chart.

## Sub-Feature / Component
`/merchant` route, RequireRole('merchant'), KPI cards (revenue 30d, orders 30d, low-stock count, pending returns), recent orders chart.

## Pre-requisites
- Completed: 82, 49

## Implementation Steps
1. `api/merchant.ts`: aggregates calls — orders count, revenue (from /orders/merchant filtered), low-stock from /inventory/merchant, pending returns from /returns/merchant.
2. `pages/merchant/Dashboard.tsx`:
   - 4 KPI cards.
   - Recent orders area chart via Recharts.
   - Recent activity feed.
3. Components: `KpiCard.tsx`, `RevenueChart.tsx`.

## Files to Create / Modify
- `frontend/src/pages/merchant/Dashboard.tsx`
- `frontend/src/components/merchant/{KpiCard,RevenueChart}.tsx`
- `frontend/src/api/merchant.ts`

## Visual Reference
@prompt_material/90-merchant-dashboard.png (TBD)

## Testing
- **Manual**: log in as merchant → dashboard renders with own data only.

## Done When
- [ ] 4 KPIs shown.
- [ ] Chart renders.
- [ ] No data from other merchants.
- [ ] Skeleton during load.
