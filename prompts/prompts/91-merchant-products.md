# 91 — Merchant Products

Read AGENTS.md first and follow strictly.

## Feature
Merchant manages own product listings.

## Sub-Feature / Component
`/merchant/products` list + `/merchant/products/new` + `/merchant/products/:id/edit` with image upload, categories, attributes.

## Pre-requisites
- Completed: 90, 23, 25

## Implementation Steps
1. `pages/merchant/Products.tsx` — table with status pill, edit/delete actions, "Add" CTA.
2. `pages/merchant/ProductForm.tsx` (shared new/edit):
   - RHF + Zod schema (title, description, price, currency, attributes JSON editor, categories multi-select, images via R2 presign).
   - Multi-image upload with drag-drop preview, progress bar.
   - Validation: at least one image.
3. `api/products.ts` extend: `create`, `update`, `delete`, `upload`.

## Files to Create / Modify
- `frontend/src/pages/merchant/Products.tsx`
- `frontend/src/pages/merchant/ProductForm.tsx`
- `frontend/src/components/merchant/{ProductTable,ImageUploader}.tsx`

## Visual Reference
@prompt_material/91-merchant-products.png (TBD)

## Testing
- **Manual**: create product → appears in storefront within seconds.

## Done When
- [ ] CRUD complete.
- [ ] Image upload via presigned URL.
- [ ] Drag-drop reorder of images.
- [ ] Validation errors inline.
- [ ] Soft delete works.
