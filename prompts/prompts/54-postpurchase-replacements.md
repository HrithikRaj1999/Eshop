# 54 — Replacements Flow

Read AGENTS.md first and follow strictly.

## Feature
Buyer requests replacement product; merchant ships new unit.

## Sub-Feature / Component
`POST /replacements`, `PUT /replacements/:id/status`, replacement order creation via Order Service.

## Pre-requisites
- Completed: 53

## Implementation Steps
1. `service/replacements.go`:
   - `Initiate`: create replacement linked to optional return.
   - `Approve`: merchant approves; calls Order Service to create replacement order (zero-amount, marked `replacement_of: <orderId>`); status→approved.
   - Lifecycle: approved → shipped → delivered → closed (mirrors order lifecycle).
2. Publish events `replacement.{state}`.

## Files to Create / Modify
- `services/postpurchase/internal/{model,repository,service,handler}/replacements.go`

## Testing
- **Unit**: state transitions.
- **Integration**: full buyer → merchant approve → shipped flow.

## Done When
- [ ] Replacement linked to original order/return.
- [ ] Replacement order created on approval.
- [ ] Events published per state.
- [ ] No charge to buyer for replacement.
