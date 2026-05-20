# 87 — Buyer Checkout + Razorpay

Read AGENTS.md first and follow strictly.

## Feature
Multi-step checkout: address → payment → confirmation.

## Sub-Feature / Component
`/checkout` route with steps; address form (RHF+Zod); calls `POST /orders/checkout`; opens Razorpay Checkout SDK; confirmation page.

## Pre-requisites
- Completed: 86, 42

## Implementation Steps
1. `pages/Checkout.tsx` — stepper with 3 steps.
2. Step 1: `AddressForm.tsx` — full_name, phone, line1, line2, city, state, pincode (IN format validated).
3. Step 2: review + place order:
   - `useMutation(api.orders.checkout, address)` returns `{razorpay_order_id, amount, key_id}`.
   - On success, dynamically load `https://checkout.razorpay.com/v1/checkout.js`.
   - Open Razorpay with options:
     ```js
     {
       key: keyId,
       amount,
       currency: 'INR',
       order_id: razorpay_order_id,
       handler: (resp) => navigate(`/checkout/confirm/${orderId}`),
       modal: { ondismiss: () => api.orders.cancelPending(orderId) }
     }
     ```
4. Step 3: confirmation page polls `GET /orders/:id` until `status='paid'` (or webhook delay grace).
5. Friendly error states for: insufficient stock, payment failed, network error.

## Files to Create / Modify
- `frontend/src/pages/Checkout.tsx`
- `frontend/src/components/checkout/{AddressForm,OrderSummary,Confirmation}.tsx`
- `frontend/src/api/orders.ts`
- `frontend/src/lib/razorpay.ts` (script loader)

## Visual Reference
@prompt_material/87-checkout.png (TBD)

## Testing
- **Manual**:
  - Place order with Razorpay test card (`4111 1111 1111 1111`).
  - Verify webhook fires → order status moves to paid.
  - Inventory deducted.
  - Cart cleared.
  - Email arrives.

## Done When
- [ ] Multi-step flow smooth.
- [ ] Razorpay modal opens with correct order.
- [ ] Test payment succeeds.
- [ ] Confirmation reflects paid state.
- [ ] Insufficient stock at checkout shown cleanly.
- [ ] Modal dismiss cancels pending order.
