# 56 — React Email Templates

Read AGENTS.md first and follow strictly.

## Feature
HTML email templates compiled via React Email (server-side render at notification-send time).

## Sub-Feature / Component
React Email templates for each event; rendered to HTML+text by Node tool; templates compiled and embedded in Go binary at build time.

## Pre-requisites
- Completed: 55

## Implementation Steps
1. `services/notification/internal/templates/email/` — React project with `react-email` CLI.
2. Templates:
   - `welcome.tsx` — welcome new user.
   - `order-confirmation.tsx` — items, total, ETA.
   - `order-shipped.tsx` — tracking link.
   - `order-delivered.tsx` — review CTA.
   - `return-approved.tsx`.
   - `refund-processed.tsx` — amount + ETA in bank.
   - `account-blocked.tsx`.
   - `export-ready.tsx` — download link.
3. Each template props-typed (`buyerName`, `orderId`, `items`, etc.).
4. Build step: `pnpm email:render` generates `templates/dist/*.html` (raw HTML with `{{placeholders}}`).
5. Go `sender/render.go` uses `text/template` to substitute placeholders.
6. Brand: logo from `prompts/assets/images/`.

## Files to Create / Modify
- `services/notification/internal/templates/email/*.tsx`
- `services/notification/internal/templates/package.json`
- `services/notification/internal/templates/dist/*.html` (generated)
- `services/notification/internal/sender/render.go`

## Testing
- **Manual**: `pnpm email:dev` previews each template; `pnpm email:render` outputs HTML.
- Send to Mailhog → visual check.

## Done When
- [ ] All 8 templates exist.
- [ ] Generated HTML renders cleanly in Mailhog.
- [ ] Placeholders substituted correctly.
- [ ] Brand assets included.
