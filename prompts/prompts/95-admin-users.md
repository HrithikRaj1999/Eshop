# 95 — Admin Users

Read AGENTS.md first and follow strictly.

## Feature
Admin manages user accounts.

## Sub-Feature / Component
`/admin/users` table with filters (role, blocked), actions (block, delete, change role).

## Pre-requisites
- Completed: 82, 19

## Implementation Steps
1. `pages/admin/Users.tsx`:
   - Paginated table with filters.
   - Actions per row: View profile, Block, Delete, Promote/Demote role.
2. Confirmation dialogs for destructive actions with reason input.

## Files to Create / Modify
- `frontend/src/pages/admin/Users.tsx`
- `frontend/src/api/admin.ts`

## Visual Reference
@prompt_material/95-admin-users.png (TBD)

## Testing
- **Manual**: block a test merchant → next login fails.

## Done When
- [ ] Table paginated + filtered.
- [ ] Block/delete with reason captured.
- [ ] Reason ends up in audit.
- [ ] Confirmation dialogs prevent accidents.
