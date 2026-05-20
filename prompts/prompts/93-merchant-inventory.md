# 93 — Merchant Inventory

Read AGENTS.md first and follow strictly.

## Feature
Merchant manages stock levels.

## Sub-Feature / Component
`/merchant/inventory` table with inline edit for `qty_available` + `low_stock_threshold`; low-stock filter.

## Pre-requisites
- Completed: 91, 35

## Implementation Steps
1. `pages/merchant/Inventory.tsx`:
   - Table: product, current stock, reserved, threshold, status (in-stock / low / out).
   - Inline edit qty + threshold.
   - Filter "low stock only".
2. `useMutation(api.inventory.update)` per row.

## Files to Create / Modify
- `frontend/src/pages/merchant/Inventory.tsx`
- `frontend/src/api/inventory.ts`

## Visual Reference
@prompt_material/93-merchant-inventory.png (TBD)

## Testing
- **Manual**: edit stock → saves; low-stock filter narrows.

## Done When
- [ ] Inline edit works.
- [ ] Optimistic update + rollback on error.
- [ ] Filter functional.
- [ ] Status pill reflects threshold.
