# Stage 2 — Core Feature Slices

**Goal:** repeat the walking-skeleton loop for 3 more slices, growing the app
into something usable. Still no auth/events/payment — keep it plain. Each slice =
backend MVC + frontend page + verify on screen.

**Roles:** Backend + Frontend pair per slice against an agreed contract.

---

## Slice 2a — Product detail — prompt [85](../../prompts/prompts/85-buyer-product-detail.md)
- Contract: `GET /products/:id -> {data: product}`.
- Backend: add repo `GetByID` + handler. (Add Redis cache later — Stage 5.)
- Frontend: detail page, route `/product/:id`, `useQuery(['product', id])`.

## Slice 2b — Cart (new service: `cart`) — prompts [30](../../prompts/prompts/30-cart-skeleton.md)–[32](../../prompts/prompts/32-cart-api.md), [86](../../prompts/prompts/86-buyer-cart.md)
- **Second service appears.** Redis-only, no SQL.
- Contract: `GET /cart`, `POST /cart/items`, `PUT/DELETE /cart/items/:pid`, `DELETE /cart`.
- Backend: `cart` service, Redis hash `cart:{userId}` (use a fixed dev user id until auth lands).
- Frontend: cart drawer, Zustand for local cart UI state, server cart via TanStack Query.

## Slice 2c — Basic checkout (no payment yet) (new service: `order`) — prompts [40](../../prompts/prompts/40-order-skeleton.md)–[42](../../prompts/prompts/42-order-checkout-flow.md)
- **Third service.** Just turn a cart into an `orders` row. No Razorpay, no events, no inventory reserve yet (those are depth passes).
- Contract: `POST /orders/checkout {cartId} -> {data: {orderId, status:"created"}}`.
- Backend: `order` service, `orders` + `order_items` tables, simple insert.
- Frontend: checkout page → shows order confirmation.

## How services talk (for now)
Frontend calls each service directly by port (`:8082` catalog, `:8083` cart,
`:8084` order). **No gateway yet** — it arrives in Stage 3 with auth. Keep a
`VITE_API_*` per service in dev.

## Local verify
```bash
go run ./services/catalog & go run ./services/cart & go run ./services/order &
cd frontend && pnpm dev
# browse list → open detail → add to cart → checkout → see order confirmation
```

## Exit gate
- [ ] Browse → detail → cart → checkout works fully in the browser.
- [ ] Three services run locally; each MVC-clean.
- [ ] Frontend has real pages for all four slices (list, detail, cart, checkout).
- [ ] Lint + tests green per service.
- [ ] Commits per slice.

## Senior-dev note
At the end of Stage 2 you have a *working shop* with no security, payments, or
async. That's intentional — it's the stable base every depth pass upgrades. Resist
adding patterns mid-slice.
