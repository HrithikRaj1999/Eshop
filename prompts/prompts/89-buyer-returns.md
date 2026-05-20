# 89 — Buyer Returns

Read AGENTS.md first and follow strictly.

## Feature
Buyer initiates return on delivered orders.

## Sub-Feature / Component
"Request return" button on `/orders/:id` (delivered orders within window); modal form with reason, qty, evidence upload; `/returns` history page.

## Pre-requisites
- Completed: 88, 52

## Implementation Steps
1. `components/returns/RequestReturnDialog.tsx`:
   - Selects line item.
   - Reason dropdown (damaged, wrong, not as described, other).
   - Qty (≤ ordered qty).
   - Evidence images (presigned R2 upload — reuse upload helper).
2. `pages/Returns.tsx` — buyer return history with status.
3. `pages/ReturnDetail.tsx` — timeline (requested → approved → received → refunded).

## Files to Create / Modify
- `frontend/src/components/returns/RequestReturnDialog.tsx`
- `frontend/src/pages/Returns.tsx`
- `frontend/src/pages/ReturnDetail.tsx`
- `frontend/src/api/returns.ts`

## Visual Reference
@prompt_material/89-returns.png (TBD)

## Testing
- **Manual**: request return → appears in list → merchant approves → status updates.

## Done When
- [ ] Return window enforced UI-side too.
- [ ] Evidence upload works.
- [ ] List + detail + timeline render.
- [ ] Status updates live (poll or Realtime).
