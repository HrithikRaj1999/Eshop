# 49 — Order Admin Analytics

Read AGENTS.md first and follow strictly.

## Feature
Admin revenue + top-seller analytics.

## Sub-Feature / Component
`GET /admin/orders/analytics?period=7d|30d|90d|1y` returning revenue, order count, top merchants, top products.

## Pre-requisites
- Completed: 45

## Implementation Steps
1. `repository/analytics.go`:
   - `RevenueByDay(ctx, from, to)` — `SELECT date_trunc('day', paid_at), sum(total_paise)`.
   - `TopMerchants(ctx, from, to, n)` — sum by merchant_id from order_items.
   - `TopProducts(ctx, from, to, n)`.
   - `OrderCount(ctx, from, to, statusFilter)`.
2. Cache results in Redis 5min (`analytics:{period}:{date}`).
3. `service/analytics.go`: aggregates and shapes for frontend chart consumption.
4. `handler/analytics.go`: single endpoint with `period` query param.

## Files to Create / Modify
- `services/order/internal/{repository,service,handler}/analytics.go`

## Testing
- **Unit**: aggregation correctness on fixed test data.
- **Integration**: insert 30 orders, query analytics, validate sums.
- **Manual**: response shapes for charts.

## Done When
- [ ] All metrics returned.
- [ ] Cache reduces DB load.
- [ ] Period boundaries inclusive on `from`, exclusive on `to`.
- [ ] Admin-only at gateway level.
