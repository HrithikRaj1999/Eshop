# 48 — Async Heavy Export

Read AGENTS.md first and follow strictly.

## Feature
Buyer requests "orders from last 5 years" — runs in background, emails result link.

## Sub-Feature / Component
`POST /orders/export` returns 202 + job_id; worker consumer processes from RabbitMQ; result CSV uploaded to R2; `export.ready` event triggers notification.

## Pre-requisites
- Completed: 45, 25 (R2)

## Implementation Steps
1. `model/export.go`: `ExportRequest` (from, to, format=csv|json).
2. `handler/export.go`: `POST /orders/export` → insert `export_jobs` row (status=queued) → publish to RabbitMQ queue `exports` → 202 with `job_id`.
3. `consumer/export_worker.go`:
   - Subscribes to `exports` queue.
   - Stream-query orders in batches (avoid loading all in memory).
   - Write CSV to temp file.
   - Upload to R2 at `exports/{buyerId}/{jobId}.csv` with 7-day signed URL.
   - Update job status='done', `result_url`.
   - Publish `export.ready` event with `{job_id, buyer_id, result_url}` → Notification sends email.
4. `handler/export.go` GET `/orders/export/:job_id` returns status + url if ready.

## Files to Create / Modify
- `services/order/internal/model/export.go`
- `services/order/internal/handler/export.go`
- `services/order/internal/consumer/export_worker.go`
- `services/order/cmd/main.go`

## Testing
- **Unit**: worker handles 0 orders, 10 orders, 10k orders without OOM (use streaming SQL).
- **Integration**: request export → poll job status → eventually 'done' with URL → download CSV.
- **Manual**: insert 1000 orders, request export, observe queue depth in RabbitMQ Mgmt UI, observe upload to R2.

## Done When
- [ ] 202 returned immediately.
- [ ] Worker processes in background.
- [ ] CSV uploaded to R2 with signed URL.
- [ ] Email sent with link via `export.ready`.
- [ ] No request timeout for large exports.
