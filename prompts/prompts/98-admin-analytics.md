# 98 — Admin Analytics

Read AGENTS.md first and follow strictly.

## Feature
Admin business analytics.

## Sub-Feature / Component
`/admin/analytics` with revenue chart, top merchants, top products, GMV, AOV, conversion funnel.

## Pre-requisites
- Completed: 49, 95

## Implementation Steps
1. `pages/admin/Analytics.tsx`:
   - Period selector (7d, 30d, 90d, 1y, custom).
   - Charts via Recharts:
     - Revenue trendline.
     - Orders/day.
     - Top 10 merchants by revenue.
     - Top 10 products by units.
     - Refund rate %.
2. KPI cards: GMV, AOV, total orders, total refunds.
3. Export current view as CSV.

## Files to Create / Modify
- `frontend/src/pages/admin/Analytics.tsx`
- `frontend/src/components/admin/charts/*.tsx`

## Visual Reference
@prompt_material/98-admin-analytics.png (TBD)

## Testing
- **Manual**: sample data → charts render with correct totals.

## Done When
- [ ] All charts render.
- [ ] Period selector updates queries.
- [ ] KPIs correct against DB.
- [ ] CSV export works.
