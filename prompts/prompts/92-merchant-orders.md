# 92 — Merchant Orders

Read AGENTS.md first and follow strictly.

## Feature
Merchant manages incoming orders.

## Sub-Feature / Component
`/merchant/orders` list + detail with status update + tracking input.

## Pre-requisites
- Completed: 91, 46, 47

## Implementation Steps
1. `pages/merchant/Orders.tsx`:
   - Table: order id, buyer, items (own only), total, status, placed_at.
   - Filters: status, date range, search.
2. `pages/merchant/OrderDetail.tsx`:
   - Items list with statuses.
   - "Add tracking" inline form (provider dropdown + number).
   - "Update status" buttons (Paid → Packed → Shipped → Delivered).
3. Realtime: subscribe to order updates via Supabase Realtime for live status reflection.

## Files to Create / Modify
- `frontend/src/pages/merchant/Orders.tsx`
- `frontend/src/pages/merchant/OrderDetail.tsx`
- `frontend/src/components/merchant/TrackingForm.tsx`

## Visual Reference
@prompt_material/92-merchant-orders.png (TBD)

## Testing
- **Manual**: add tracking → buyer sees within 1s (realtime).

## Done When
- [ ] Merchant sees own orders only.
- [ ] Status updates persist.
- [ ] Tracking saved.
- [ ] Realtime update visible.
