# Private network: every box gets a 10.0.1.x address and talks to peers over
# this link. Inter-service traffic never leaves Hetzner's internal network.
resource "hcloud_network" "eshop" {
  name     = "eshop-net"
  ip_range = "10.0.0.0/16"
}

resource "hcloud_network_subnet" "eshop" {
  network_id   = hcloud_network.eshop.id
  type         = "cloud"
  network_zone = var.network_zone
  ip_range     = "10.0.1.0/24"
}

# SSH key registered once, attached to every box.
resource "hcloud_ssh_key" "admin" {
  name       = "eshop-admin"
  public_key = var.ssh_public_key
}

# ---------------------------------------------------------------------------
# Firewall — default-deny inbound from the public internet.
#
# No box exposes an HTTP port publicly. The gateway box reaches the internet
# via an OUTBOUND cloudflared tunnel (it dials Cloudflare; nothing dials in),
# so no public ingress rule is needed for app traffic at all.
#
# Only SSH from your admin IP is allowed, for debugging. Service-to-service
# traffic flows over the private network, which this public firewall does
# not touch.
# ---------------------------------------------------------------------------
resource "hcloud_firewall" "eshop" {
  name = "eshop-fw"

  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "22"
    source_ips = [var.admin_ip_cidr]
  }

  rule {
    direction  = "in"
    protocol   = "icmp"
    source_ips = [var.admin_ip_cidr]
  }
}
