# 52 — Returns Initiate + List + Approve

Read AGENTS.md first and follow strictly.

## Feature
Buyer initiates returns; merchant approves/rejects.

## Sub-Feature / Component
`POST /returns`, `GET /returns`, `GET /returns/:id`, `GET /returns/merchant`, `PUT /returns/:id/approve`.

## Pre-requisites
- Completed: 51

## Implementation Steps
1. `service/returns.go`:
   - `Initiate`: validate order is delivered and within return window (7 days from `delivered_at`); insert return; publish `return.requested`; audit.
   - `Approve`: merchant-only; status→approved; publish `return.approved`.
   - `Reject`: merchant-only with note; status→rejected.
2. `handler/returns.go`: standard endpoints with role enforcement.
3. Evidence images: presigned R2 upload (reuse catalog upload pattern).

## Files to Create / Modify
- `services/postpurchase/internal/{model,repository,service,handler}/returns.go`
- `services/postpurchase/cmd/main.go`

## Testing
- **Unit**: each transition + window check.
- **Integration**: buyer initiates, merchant approves, status persists.

## Done When
- [ ] Return window enforced.
- [ ] Only buyer of order can initiate.
- [ ] Only merchant of product can approve/reject.
- [ ] Events published.
