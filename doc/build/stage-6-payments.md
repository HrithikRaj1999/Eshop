# Stage 6 — Depth Pass: Payments (Razorpay)

**Goal:** turn the Stage 2 "basic checkout" into a real paid order with a secure,
idempotent webhook. Builds on the Stage 4 outbox.

**Roles:** Backend (Razorpay + webhook). Frontend (Razorpay checkout SDK).

---

## 6.1 Checkout creates a Razorpay order — prompt [42](../../prompts/prompts/42-order-checkout-flow.md)
- `POST /orders/checkout` (idempotency key) → reserve inventory → create Razorpay order → return payment params.

## 6.2 Webhook — prompt [44](../../prompts/prompts/44-order-razorpay-webhook.md)
- `POST /orders/webhook/razorpay`: **HMAC verify** (`X-Razorpay-Signature`) before any side effect.
- On `payment.captured`: mark order paid + write `payment.captured` to outbox **in the same tx**.
- **Idempotent**: dedup by `payment_id` (Redis set / `payments.processed`). Replays = no-op.

## 6.3 Frontend — prompt [87](../../prompts/prompts/87-buyer-checkout-razorpay.md)
- `razorpay-checkout.js`; on success the webhook (server-side) drives state, not the client.

## Local verify (test mode)
```bash
# checkout → Razorpay order id + params
# simulate signed payment.captured webhook → order paid, outbox written
# replay same webhook → idempotent (no double)
# bad signature → rejected, no state change
```

## Exit gate
- [ ] Checkout idempotent; webhook HMAC-verified.
- [ ] payment.captured marks paid + outbox row, one tx.
- [ ] Webhook replay is a no-op.
- [ ] Lint + tests green.

## Senior-dev note
Trust the webhook, not the browser, for payment state. The client can lie or
drop; the signed server-to-server webhook is the source of truth.
