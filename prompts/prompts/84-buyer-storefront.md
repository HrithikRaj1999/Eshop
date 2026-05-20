# 84 — Buyer Storefront

Read AGENTS.md first and follow strictly.

## Feature
Public product listing page with search, filters, sort, pagination.

## Sub-Feature / Component
`/` (or `/shop`) route — hero or category strip, product grid, sidebar filters, URL-driven state.

## Pre-requisites
- Completed: 82, 27 (catalog search API)

## Implementation Steps
1. `api/products.ts`: `list(filters)` → `GET /products?...` via axios with Bearer (if signed in) or anon.
2. `pages/Storefront.tsx`:
   - URL state: search query in `?q=...`, filters in `?category=...&minPrice=...`, sort in `?sort=...`, page in `?page=...`.
   - TanStack Query `useQuery(['products', filters], () => api.products.list(filters))`.
   - Skeleton during loading.
3. Components:
   - `SearchBar.tsx` — debounced input.
   - `FilterSidebar.tsx` — checkbox category list, price range slider.
   - `SortSelect.tsx`.
   - `ProductCard.tsx` — image, title, price, merchant badge, hover state.
   - `ProductGrid.tsx`.
   - `Pagination.tsx` (shadcn).
4. Empty state with illustration when no results.
5. SEO: each product card linked to `/product/:id` (SPA navigation).
6. Hero/banner: editorial-style headline + tagline + CTA (NOT generic ecommerce hero).

## Files to Create / Modify
- `frontend/src/api/products.ts`
- `frontend/src/pages/Storefront.tsx`
- `frontend/src/components/storefront/*.tsx`
- `frontend/src/router.tsx`

## Visual Reference
@prompt_material/84-storefront.png (TBD)

## Testing
- **Unit**: filter changes update URL; back/forward navigates state.
- **Manual**:
  - Search "shoe" → grid updates.
  - Filter by category → narrows.
  - Sort by price asc → ordered.
  - Pagination works.

## Done When
- [ ] All filters in URL.
- [ ] URL shareable (paste → reproduces state).
- [ ] Loading skeleton appears.
- [ ] Empty state designed.
- [ ] Hero is intentional, not template-default.
- [ ] No mock data — real API.
