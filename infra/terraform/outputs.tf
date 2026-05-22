output "gateway_public_ip" {
  description = "Public IPv4 of the gateway box (SSH + cloudflared host)."
  value       = try(hcloud_server.node["gateway"].ipv4_address, null)
}

output "private_ips" {
  description = "Service -> private IP map. Use for SSH-via-jumphost and debugging."
  value       = { for k, s in hcloud_server.node : k => one(s.network).ip }
}

output "ssh_targets" {
  description = "Copy/paste SSH commands. Non-gateway boxes are reachable only through the gateway as a jump host."
  value = {
    for k, s in hcloud_server.node :
    k => (
      var.services[k].group == "edge"
      ? "ssh root@${s.ipv4_address}"
      : "ssh -J root@${hcloud_server.node["gateway"].ipv4_address} root@${one(s.network).ip}"
    )
  }
}

output "monthly_cost_if_left_on" {
  description = "Reminder: these boxes bill until destroyed. Run `make down` when done."
  value       = "~$0.06/hr while up. DESTROY after each session — `terraform destroy` (make down)."
}
