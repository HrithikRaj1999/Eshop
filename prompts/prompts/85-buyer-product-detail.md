# 85 — Buyer Product Detail

Read AGENTS.md first and follow strictly.

## Feature
Product detail page with image gallery, attributes, add-to-cart.

## Sub-Feature / Component
`/product/:id` — image carousel, title/price/desc, qty selector, add-to-cart CTA, "merchant" card, related products.

## Pre-requisites
- Completed: 84, 32 (cart API)

## Implementation Steps
1. `api/products.ts` → `getById(id)`.
2. `api/cart.ts` → `addItem(productId, qty)`.
3. `pages/ProductDetail.tsx`:
   - `useQuery(['product', id])`.
   - `useMutation(api.cart.addItem)` → on success toast + invalidate cart query.
4. Components:
   - `ImageGallery.tsx` — main image + thumbnails, keyboard-accessible, zoom on hover.
   - `QtySelector.tsx`.
   - `MerchantCard.tsx` — name + rating placeholder.
   - `RelatedProducts.tsx` — based on category.
5. 404 state if product not found.

## Files to Create / Modify
- `frontend/src/pages/ProductDetail.tsx`
- `frontend/src/components/product/*.tsx`
- `frontend/src/api/cart.ts`
- `frontend/src/router.tsx`

## Visual Reference
@prompt_material/85-product-detail.png (TBD)

## Testing
- **Unit**: add-to-cart success path; quantity bounds.
- **Manual**: visit detail page, add to cart, see toast, cart badge updates.

## Done When
- [ ] Gallery accessible (keyboard arrows).
- [ ] Add-to-cart works.
- [ ] Cart badge increments.
- [ ] 404 designed.
- [ ] Loading skeleton.
- [ ] Image lazy-loaded with explicit dimensions.
