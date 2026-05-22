# Eshop Infra — Multi-Host Learning Stack (Hetzner + Terraform)

Provisions the **10-box ephemeral topology**: one VPS per service, on a private
network, fronted by a single Cloudflare Tunnel. Built to be created on demand,
learned on, and **destroyed every session** so cost stays at ~$2–3/month.

> **Cost discipline is the whole point.** Hetzner bills per hour *while a server
> exists* — a powered-off box still bills. `terraform destroy` (`make down`) is
> the only thing that stops the meter. ~$0.06/hr up; ~$40/mo if you forget.

## Topology

| Box | Group | Runs | Public? | Private IP |
|---|---|---|---|---|
| gateway | edge | Gateway + cloudflared tunnel | tunnel only | 10.0.1.10 |
| identity | app | Identity | private | 10.0.1.11 |
| catalog | app | Catalog | private | 10.0.1.12 |
| cart | app | Cart | private | 10.0.1.13 |
| order | app | Order + outbox poller | private | 10.0.1.14 |
| inventory | app | Inventory | private | 10.0.1.15 |
| postpurchase | app | Post-Purchase | private | 10.0.1.16 |
| workers | workers | Notification + Audit daemons | private | 10.0.1.17 |
| msgcache | msg | Redis + RabbitMQ | private | 10.0.1.18 |
| search | search | Elasticsearch + Kibana | private | 10.0.1.19 |

Postgres + Auth = **Supabase** (external free tier, off-box). Survives destroy.

## Network & security model

- Private network `10.0.0.0/16`, subnet `10.0.1.0/24`. Services talk peer-to-peer
  over private IPs injected via cloud-init env. No public service ports.
- Firewall: default-deny inbound. Only **SSH from your `admin_ip_cidr`** is open.
- Only the **gateway** box has a public IPv4, and even it serves traffic via an
  **outbound** cloudflared tunnel — nothing dials in. Non-gateway boxes are
  reached over SSH using the gateway as a jump host (`ssh -J`).

## Prerequisites

1. Hetzner Cloud account + API token (Project → Security → API Tokens).
2. SSH keypair (`ssh-keygen -t ed25519`).
3. Terraform ≥ 1.6.
4. Service images pushed to a registry (`ghcr_image_prefix`). Until they exist,
   `app`/`edge`/`workers` containers will fail to pull — `msg`/`search` boxes use
   public images and come up regardless, which is enough to learn the infra.

## Usage

```bash
export TF_VAR_hcloud_token="<token>"          # never commit
cp terraform.tfvars.example terraform.tfvars  # fill ssh key + admin IP + region

make init
make plan      # preview
make up        # create (START billing)
make ssh       # print SSH commands

# ... learn: inspect private networking, restart containers, watch failover ...

make down      # DESTROY (STOP billing) — do this every session
```

## Secrets

Cloud-init writes `/opt/eshop/.env` with non-secret wiring (peer IPs, ports).
Real secrets (Supabase DB URL, Razorpay, Resend, `CLOUDFLARE_TUNNEL_TOKEN`) are
**delivered out-of-band** — scp the file or use a secrets agent after boot:

```bash
scp .env.prod root@<gateway-ip>:/opt/eshop/.env && \
  ssh root@<gateway-ip> 'docker restart gateway cloudflared'
```

Never bake secrets into the templates or `terraform.tfvars`.

## Scaling the topology

Everything fans out from the `services` map in [variables.tf](variables.tf).
Add a box = add a map entry (name, server_type, group, private_ip). Remove =
delete the entry. `servers.tf` never changes. This is the multi-host lesson:
declarative fleet, one source of truth.
