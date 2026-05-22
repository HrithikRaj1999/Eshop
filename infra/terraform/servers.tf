# One server per entry in var.services. Edit the map in variables.tf to scale
# the topology; this block never changes.
resource "hcloud_server" "node" {
  for_each = var.services

  name        = "eshop-${each.key}"
  server_type = each.value.server_type
  image       = var.image
  location    = var.location
  ssh_keys    = [hcloud_ssh_key.admin.id]

  # Public IPv4 only on the gateway box (it still dials out via cloudflared,
  # but a public IP eases first-boot debugging). All others are private-only
  # to cut the per-IP charge and shrink the attack surface.
  public_net {
    ipv4_enabled = each.value.group == "edge"
    ipv6_enabled = false
  }

  network {
    network_id = hcloud_network.eshop.id
    ip         = each.value.private_ip
  }

  firewall_ids = [hcloud_firewall.eshop.id]

  # cloud-init bootstraps Docker and starts this box's container(s). The
  # template is chosen by group; all boxes get the full private-IP map so a
  # service can find its dependencies (msgcache, search) by address.
  user_data = templatefile("${path.module}/cloud-init/${each.value.group}.sh.tftpl", {
    common_setup      = file("${path.module}/cloud-init/_common.sh")
    service_name      = each.key
    service_port      = each.value.port
    image_ref         = "${var.ghcr_image_prefix}/${each.key}:${var.image_tag}"
    ghcr_image_prefix = var.ghcr_image_prefix
    image_tag         = var.image_tag
    redis_addr        = "${var.services["msgcache"].private_ip}:6379"
    rabbitmq_addr     = "amqp://guest:guest@${var.services["msgcache"].private_ip}:5672/"
    es_addr           = "http://${var.services["search"].private_ip}:9200"
  })

  depends_on = [hcloud_network_subnet.eshop]

  labels = {
    project = "eshop"
    group   = each.value.group
  }
}
