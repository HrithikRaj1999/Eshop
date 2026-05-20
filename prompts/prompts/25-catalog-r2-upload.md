# 25 — Catalog R2 Image Upload

Read AGENTS.md first and follow strictly.

## Feature
Merchants upload product images directly to Cloudflare R2 via presigned URLs.

## Sub-Feature / Component
`POST /upload/image` returning presigned PUT URL; backend records URL on product update; image variants via Cloudflare Image Resizing query params.

## Pre-requisites
- Completed: 23
- R2 bucket provisioned (prompt 04); access key + secret in env.

## Implementation Steps
1. `internal/storage/r2.go`:
   - Init `s3.Client` with R2 endpoint (`https://<account>.r2.cloudflarestorage.com`), region `auto`.
   - `PresignPut(ctx, key, contentType, ttl)` returns URL.
   - Validate content type allowlist: `image/jpeg`, `image/png`, `image/webp`.
2. `handler/upload.go`:
   - `POST /upload/image` — body `{filename, contentType, productId(optional)}`.
   - Generate key `products/{merchantId}/{uuid}.{ext}`.
   - Validate contentType, file size hint (header `X-Content-Length` ≤ 5 MB).
   - Return `{uploadUrl, publicUrl}`.
3. `publicUrl` template: `https://cdn.<domain>/{key}` (Cloudflare R2 public bucket route).
4. Variants: frontend uses `?width=400` query for Cloudflare Image Resizing (configured via Cloudflare dashboard).

## Files to Create / Modify
- `services/catalog/internal/storage/r2.go`
- `services/catalog/internal/handler/upload.go`
- `services/catalog/cmd/main.go`

## Testing
- **Unit**: presign returns valid URL; content-type allowlist enforced.
- **Integration**: real R2 bucket — presign + PUT actual file → object visible.
- **Manual**: as merchant, get presigned URL, `curl -X PUT <url> --data-binary @img.jpg` → 200; `curl <publicUrl>` → image returned.

## Done When
- [ ] Presigned URL functional.
- [ ] Content-type allowlist enforced.
- [ ] Image accessible via public CDN URL.
- [ ] No secrets returned to client (only presigned URL).
- [ ] Audit event emitted with image key on upload completion (webhook from R2 if available, or client-confirmed).
