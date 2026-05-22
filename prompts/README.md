# Eshop Prompts

Build the platform feature by feature. Each prompt is one self-contained instruction for an AI coding agent.

## How to use

1. Read [AGENTS.md](./AGENTS.md) once at the start of every session — it locks the stack and conventions.
2. Run prompts in numerical order. Each prompt declares its own pre-requisites; skipping ahead breaks the dependency chain.
3. Tick every `## Done When` checkbox before moving to the next prompt.
4. Commit referencing the prompt number: `feat(catalog): add product search endpoint  ↵  Implements prompt 27.`

## Folder layout

```
prompts/
├── AGENTS.md           # cross-cutting rules — locked stack, conventions, mandatory patterns
├── assets/             # brand fonts + images reused by frontend prompts
├── prompt_material/    # numbered screen mockups (PNG/Figma exports) for UI prompts
└── prompts/            # the 70+ numbered prompt files (this directory)
```

## Catalogue

### Phase 0 — Setup
| # | Title |
|---|---|
| [01](./prompts/01-monorepo-init.md) | Monorepo init |
| [02](./prompts/02-shared-pkg-skeleton.md) | Shared pkg/ skeleton |
| [03](./prompts/03-docker-compose-dev.md) | Docker Compose dev stack |
| [04](./prompts/04-terraform-fleet.md) | Terraform Hetzner fleet + Cloudflare config |
| [05](./prompts/05-observability-init.md) | Observability init |
| [06](./prompts/06-github-actions-ci.md) | GitHub Actions CI/CD |

### Phase 1 — Gateway + Identity
| # | Title |
|---|---|
| [10](./prompts/10-gateway-skeleton.md) | Gateway skeleton |
| [11](./prompts/11-gateway-middleware-core.md) | Gateway core middleware |
| [12](./prompts/12-gateway-supabase-jwt.md) | Gateway Supabase JWT |
| [13](./prompts/13-gateway-rate-limit.md) | Gateway rate limiting |
| [14](./prompts/14-gateway-routing.md) | Gateway reverse-proxy routing |
| [15](./prompts/15-gateway-deploy.md) | Gateway deploy (Hetzner + Cloudflare Tunnel) |
| [16](./prompts/16-identity-skeleton.md) | Identity service skeleton |
| [17](./prompts/17-identity-profile-schema.md) | Identity profile schema + RLS |
| [18](./prompts/18-identity-profile-endpoints.md) | Identity profile endpoints |
| [19](./prompts/19-identity-admin-endpoints.md) | Identity admin endpoints |
| [20](./prompts/20-identity-events.md) | Identity event publishing |

### Phase 2 — Catalog
| # | Title |
|---|---|
| [21](./prompts/21-catalog-skeleton.md) | Catalog skeleton |
| [22](./prompts/22-catalog-schema-rls.md) | Catalog schema + RLS |
| [23](./prompts/23-catalog-product-crud.md) | Catalog product CRUD |
| [24](./prompts/24-catalog-elastic-sync.md) | Catalog Elasticsearch sync |
| [25](./prompts/25-catalog-r2-upload.md) | Catalog R2 image upload |
| [26](./prompts/26-catalog-redis-cache.md) | Catalog Redis cache |
| [27](./prompts/27-catalog-public-search.md) | Catalog public search |
| [28](./prompts/28-catalog-admin-moderation.md) | Catalog admin moderation |
| [29](./prompts/29-self-host-elasticsearch.md) | Self-host Elasticsearch on the search box |

### Phase 3 — Cart + Inventory
| # | Title |
|---|---|
| [30](./prompts/30-cart-skeleton.md) | Cart skeleton |
| [31](./prompts/31-cart-redis-ops.md) | Cart Redis operations |
| [32](./prompts/32-cart-api.md) | Cart HTTP API |
| [33](./prompts/33-inventory-skeleton.md) | Inventory skeleton |
| [34](./prompts/34-inventory-schema.md) | Inventory schema + RLS |
| [35](./prompts/35-inventory-crud.md) | Inventory stock CRUD |
| [36](./prompts/36-inventory-reservation.md) | Inventory reservation pattern |
| [37](./prompts/37-inventory-deduct-confirm.md) | Inventory deduct on payment |

### Phase 4 — Order + Razorpay
| # | Title |
|---|---|
| [40](./prompts/40-order-skeleton.md) | Order skeleton |
| [41](./prompts/41-order-schema.md) | Order schema + RLS + outbox |
| [42](./prompts/42-order-checkout-flow.md) | Order checkout flow |
| [43](./prompts/43-order-outbox-pattern.md) | Order transactional outbox |
| [44](./prompts/44-order-razorpay-webhook.md) | Razorpay webhook handler |
| [45](./prompts/45-order-history-detail.md) | Order history + detail |
| [46](./prompts/46-order-tracking-update.md) | Merchant tracking update |
| [47](./prompts/47-order-status-update.md) | Merchant status update |
| [48](./prompts/48-order-export-async.md) | Async heavy export |
| [49](./prompts/49-order-admin-analytics.md) | Order admin analytics |

### Phase 5 — Post-Purchase + Notification
| # | Title |
|---|---|
| [50](./prompts/50-postpurchase-skeleton.md) | Post-purchase skeleton |
| [51](./prompts/51-postpurchase-schema.md) | Post-purchase schema + RLS |
| [52](./prompts/52-postpurchase-returns.md) | Returns initiate + list + approve |
| [53](./prompts/53-postpurchase-razorpay-refund.md) | Razorpay refund |
| [54](./prompts/54-postpurchase-replacements.md) | Replacements flow |
| [55](./prompts/55-notification-skeleton.md) | Notification consumer skeleton |
| [56](./prompts/56-notification-react-email-templates.md) | React Email templates |
| [57](./prompts/57-notification-resend-sender.md) | Resend sender + logs |
| [58](./prompts/58-notification-dlq.md) | Notification DLQ + retry |

### Phase 6 — Audit Service
| # | Title |
|---|---|
| [60](./prompts/60-audit-skeleton.md) | Audit skeleton |
| [61](./prompts/61-audit-schema.md) | Audit schema + RLS |
| [62](./prompts/62-audit-consumer.md) | Audit RabbitMQ consumer |
| [63](./prompts/63-audit-elastic-index.md) | Audit Elasticsearch index |
| [64](./prompts/64-audit-admin-list.md) | Audit admin list endpoint |
| [65](./prompts/65-audit-entity-history.md) | Audit entity history |
| [66](./prompts/66-audit-elastic-search.md) | Audit ES full-text search |
| [67](./prompts/67-audit-kibana-dashboard.md) | Audit Kibana dashboard |

### Phase 7 — Observability
| # | Title |
|---|---|
| [70](./prompts/70-otel-instrument-services.md) | OTel instrument all services |
| [71](./prompts/71-loki-log-shipping.md) | Loki log shipping |
| [72](./prompts/72-prom-metrics.md) | Prometheus RED metrics |
| [73](./prompts/73-tempo-traces.md) | Tempo traces end-to-end |
| [74](./prompts/74-grafana-dashboards.md) | Grafana dashboards |
| [75](./prompts/75-alerts-baseline.md) | Alerts baseline |

### Phase 8 — Frontend (UI/UX)
| # | Title | Mockup |
|---|---|---|
| [80](./prompts/80-frontend-init.md) | Frontend init | — |
| [81](./prompts/81-design-system-tokens.md) | Design system tokens | `81-design-system.png` |
| [82](./prompts/82-shadcn-components-import.md) | Import shadcn components | — |
| [83](./prompts/83-supabase-auth-pages.md) | Supabase Auth pages | `83-auth.png` |
| [84](./prompts/84-buyer-storefront.md) | Buyer storefront | `84-storefront.png` |
| [85](./prompts/85-buyer-product-detail.md) | Buyer product detail | `85-product-detail.png` |
| [86](./prompts/86-buyer-cart.md) | Buyer cart drawer | `86-cart.png` |
| [87](./prompts/87-buyer-checkout-razorpay.md) | Buyer checkout + Razorpay | `87-checkout.png` |
| [88](./prompts/88-buyer-orders.md) | Buyer orders + detail | `88-orders.png` |
| [89](./prompts/89-buyer-returns.md) | Buyer returns | `89-returns.png` |
| [90](./prompts/90-merchant-dashboard.md) | Merchant dashboard | `90-merchant-dashboard.png` |
| [91](./prompts/91-merchant-products.md) | Merchant products | `91-merchant-products.png` |
| [92](./prompts/92-merchant-orders.md) | Merchant orders | `92-merchant-orders.png` |
| [93](./prompts/93-merchant-inventory.md) | Merchant inventory | `93-merchant-inventory.png` |
| [94](./prompts/94-merchant-returns.md) | Merchant returns | `94-merchant-returns.png` |
| [95](./prompts/95-admin-users.md) | Admin users | `95-admin-users.png` |
| [96](./prompts/96-admin-moderation.md) | Admin moderation | `96-admin-moderation.png` |
| [97](./prompts/97-admin-audit-live.md) | Admin audit live timeline | `97-admin-audit.png` |
| [98](./prompts/98-admin-analytics.md) | Admin analytics | `98-admin-analytics.png` |
| [99](./prompts/99-cloudflare-pages-deploy.md) | Cloudflare Pages deploy | — |

### Phase 9 — Hardening
| # | Title |
|---|---|
| [100](./prompts/100-k6-load-test.md) | k6 load test |
| [101](./prompts/101-chaos-rabbitmq-kill.md) | Chaos: kill RabbitMQ |
| [102](./prompts/102-ddos-sim.md) | DDoS simulation |
| [103](./prompts/103-security-review.md) | Security review |

---

## Visual material

For UI prompts (80-98), drop screen mockups in `prompt_material/` named `<NN>-<slug>.png`. The prompt files reference these via `@prompt_material/<NN>-…png`. Until mockups exist, agents fall back to shadcn defaults + token-driven styling — leave a TBD note.

## Re-running prompts

Re-running a completed prompt should be idempotent — migrations check existence, files use `Edit` over `Write` where appropriate, deployments are declarative. If a prompt does not yet behave idempotently, file a fix in that prompt.
