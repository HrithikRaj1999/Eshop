# 96 — Admin Moderation

Read AGENTS.md first and follow strictly.

## Feature
Admin moderates products + returns globally.

## Sub-Feature / Component
`/admin/products` (all products incl. hidden) + force-delete; `/admin/returns` (all returns).

## Pre-requisites
- Completed: 28, 95

## Implementation Steps
1. `pages/admin/Products.tsx`: like merchant products but admin scope, with "force-delete" action.
2. `pages/admin/Returns.tsx`: all returns table, can re-assign or override decisions.

## Files to Create / Modify
- `frontend/src/pages/admin/Products.tsx`
- `frontend/src/pages/admin/Returns.tsx`

## Visual Reference
@prompt_material/96-admin-moderation.png (TBD)

## Testing
- **Manual**: force-delete a fraudulent product → removed from storefront and ES.

## Done When
- [ ] Force-delete works.
- [ ] Reason captured in audit.
- [ ] All-merchant view filterable.
