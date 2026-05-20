# 94 — Merchant Returns

Read AGENTS.md first and follow strictly.

## Feature
Merchant approves/rejects returns; triggers refunds.

## Sub-Feature / Component
`/merchant/returns` list + detail with approve/reject + "Process refund" button.

## Pre-requisites
- Completed: 92, 52, 53

## Implementation Steps
1. `pages/merchant/Returns.tsx`:
   - Table filtered to own products' returns.
   - Status pill.
2. `pages/merchant/ReturnDetail.tsx`:
   - Evidence image carousel.
   - Approve / Reject buttons (with note).
   - After approval + receipt: "Process Refund" → calls `POST /returns/:id/refund` → updates UI.

## Files to Create / Modify
- `frontend/src/pages/merchant/Returns.tsx`
- `frontend/src/pages/merchant/ReturnDetail.tsx`

## Visual Reference
@prompt_material/94-merchant-returns.png (TBD)

## Testing
- **Manual**: approve return → mark received → process refund → buyer email confirms refund.

## Done When
- [ ] Approve / reject works.
- [ ] Refund triggered.
- [ ] Idempotent under double-click.
- [ ] Status updates live.
