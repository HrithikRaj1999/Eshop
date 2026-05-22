variable "hcloud_token" {
  description = "Hetzner Cloud API token. Set via env: export TF_VAR_hcloud_token=... — NEVER commit."
  type        = string
  sensitive   = true
}

variable "ssh_public_key" {
  description = "SSH public key contents used for box admin access (read from ~/.ssh/id_ed25519.pub)."
  type        = string
}

variable "admin_ip_cidr" {
  description = "Your home/office public IP in CIDR form (e.g. 203.0.113.7/32). Only this IP may SSH in."
  type        = string
}

variable "location" {
  description = "Hetzner location. nbg1/fsn1/hel1 = EU, ash/hil = US, sin = Singapore (closest to India)."
  type        = string
  default     = "nbg1"
}

variable "network_zone" {
  description = "Hetzner network zone matching the location (eu-central, us-east, us-west, ap-southeast)."
  type        = string
  default     = "eu-central"
}

variable "image" {
  description = "Base OS image for every box."
  type        = string
  default     = "ubuntu-24.04"
}

variable "ghcr_image_prefix" {
  description = "Container image prefix where service images live, e.g. ghcr.io/<user>/eshop."
  type        = string
  default     = "ghcr.io/your-org/eshop"
}

variable "image_tag" {
  description = "Tag pulled for every service image on boot."
  type        = string
  default     = "latest"
}

# ---------------------------------------------------------------------------
# Service topology. One map entry == one VPS. Add/remove a service by editing
# this map only — servers.tf fans out over it with for_each.
#
# group drives which cloud-init template a box gets:
#   edge   -> Go service + cloudflared tunnel (only public-facing box)
#   app    -> single Go service container
#   workers-> two daemon containers (notification + audit), no inbound port
#   msg    -> redis + rabbitmq containers
#   search -> elasticsearch + kibana containers (needs more RAM)
#
# private_ip is statically assigned so services can reach each other by a
# known address injected via env — teaches static addressing without DNS.
# ---------------------------------------------------------------------------
variable "services" {
  description = "Per-box topology: server type, cloud-init group, static private IP, and exposed port."
  type = map(object({
    server_type = string
    group       = string
    private_ip  = string
    port        = optional(number, 0)
  }))

  default = {
    gateway      = { server_type = "cax11", group = "edge", private_ip = "10.0.1.10", port = 8000 }
    identity     = { server_type = "cax11", group = "app", private_ip = "10.0.1.11", port = 8081 }
    catalog      = { server_type = "cax11", group = "app", private_ip = "10.0.1.12", port = 8082 }
    cart         = { server_type = "cax11", group = "app", private_ip = "10.0.1.13", port = 8083 }
    order        = { server_type = "cax11", group = "app", private_ip = "10.0.1.14", port = 8084 }
    inventory    = { server_type = "cax11", group = "app", private_ip = "10.0.1.15", port = 8085 }
    postpurchase = { server_type = "cax11", group = "app", private_ip = "10.0.1.16", port = 8086 }
    workers      = { server_type = "cax11", group = "workers", private_ip = "10.0.1.17" }
    msgcache     = { server_type = "cax11", group = "msg", private_ip = "10.0.1.18" }
    search       = { server_type = "cax21", group = "search", private_ip = "10.0.1.19" }
  }
}
