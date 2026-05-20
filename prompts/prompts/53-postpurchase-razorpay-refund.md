# 53 — Razorpay Refund

Read AGENTS.md first and follow strictly.

## Feature
Process refund via Razorpay API after return received.

## Sub-Feature / Component
`POST /returns/:id/refund` calls Razorpay refund API; idempotent; updates return status; publishes `refund.processed`.

## Pre-requisites
- Completed: 52

## Implementation Steps
1. `client/razorpay.go`:
   - `Refund(ctx, paymentID, amountPaise, idempotencyKey) (refundID, error)`.
2. `service/refund.go`:
   - Verify return.status in ('approved','received').
   - Fetch payment_id from `orders.payments`.
   - Generate idempotency key `refund:{return_id}`.
   - Call Razorpay refund API.
   - Update `returns.status='refunded'`, `razorpay_refund_id`, `refund_amount_paise`.
   - Publish `refund.processed` event.
   - Audit emit.
3. Webhook handler for `refund.processed` Razorpay event (sometimes async) — separate `POST /webhook/razorpay-refund` endpoint with HMAC verify.

## Files to Create / Modify
- `services/postpurchase/internal/client/razorpay.go`
- `services/postpurchase/internal/service/refund.go`
- `services/postpurchase/internal/handler/refund.go`
- `services/postpurchase/internal/handler/webhook.go`

## Testing
- **Unit**: idempotency — second call with same key returns existing refund.
- **Integration**: Razorpay test mode — capture test payment, then refund, verify status.
- **Manual**: Razorpay dashboard shows refund.

## Done When
- [ ] Razorpay refund created with idempotency key.
- [ ] Duplicate refund prevented.
- [ ] Webhook handles async refund confirmation.
- [ ] `refund.processed` published.
- [ ] HMAC verified on webhook.
