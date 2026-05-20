# 88 — Buyer Orders History + Detail

Read AGENTS.md first and follow strictly.

## Feature
Buyer views past orders + tracking.

## Sub-Feature / Component
`/orders` list + `/orders/:id` detail with timeline view (placed → paid → shipped → delivered).

## Pre-requisites
- Completed: 45, 87

## Implementation Steps
1. `pages/Orders.tsx` — list with status badges, click → detail.
2. `pages/OrderDetail.tsx`:
   - Order items + totals.
   - Payment status.
   - Shipment tracking — provider + number + external link.
   - Timeline visual (4 dots progressing through states).
3. Action buttons:
   - "Request return" → opens flow (next prompt).
   - "Download invoice" (PDF generation — defer or use Browser print).
   - "Export 5-year history" → triggers async export → toast with email-when-ready.

## Files to Create / Modify
- `frontend/src/pages/Orders.tsx`
- `frontend/src/pages/OrderDetail.tsx`
- `frontend/src/components/order/{StatusBadge,Timeline}.tsx`
- `frontend/src/api/orders.ts`

## Visual Reference
@prompt_material/88-orders.png (TBD)

## Testing
- **Manual**: order list paginated; detail shows tracking; timeline reflects status.

## Done When
- [ ] History paginated.
- [ ] Detail shows timeline.
- [ ] Tracking link opens provider site.
- [ ] Async export trigger works (toast says "we'll email").
