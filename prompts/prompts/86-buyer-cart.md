# 86 — Buyer Cart Drawer

Read AGENTS.md first and follow strictly.

## Feature
Cart drawer accessible from header; review, edit qty, remove.

## Sub-Feature / Component
shadcn `Sheet` opened from header cart icon; line items with qty steppers; subtotal computed client-side; "Checkout" CTA.

## Pre-requisites
- Completed: 85

## Implementation Steps
1. `stores/cart.ts` (Zustand) — local cart state derived from server, optimistic updates.
2. `api/cart.ts` extend with update/remove/clear.
3. Component `CartDrawer.tsx`:
   - `useQuery(['cart'])` initial fetch.
   - Optimistic mutations: update qty → immediate UI change → server sync → rollback on error.
4. `CartLineItem.tsx` — image, title, qty stepper, price, remove.
5. `CartSummary.tsx` — subtotal, shipping placeholder, total.
6. "Continue Shopping" + "Checkout" CTAs.
7. Empty cart state: friendly message + CTA to storefront.

## Files to Create / Modify
- `frontend/src/stores/cart.ts`
- `frontend/src/components/cart/{CartDrawer,CartLineItem,CartSummary}.tsx`
- `frontend/src/components/header/Header.tsx` (add cart icon + badge)

## Visual Reference
@prompt_material/86-cart.png (TBD)

## Testing
- **Unit**: optimistic update rolls back on error.
- **Manual**: change qty → server updated; remove → row disappears.

## Done When
- [ ] Drawer opens on header click.
- [ ] Qty stepper updates server.
- [ ] Optimistic UI smooth.
- [ ] Subtotal recalculates live.
- [ ] Empty state designed.
