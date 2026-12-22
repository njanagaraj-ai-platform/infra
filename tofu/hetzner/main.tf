resource "hcloud_ssh_key" "admin" {
  name       = "platform"
  public_key = var.ssh_public_key
}

# A firewall with no rules blocks every connection from the internet. The server opens its own connection to Tailscale,
# and Hetzner lets the replies in.
resource "hcloud_firewall" "closed" {
  name = "platform"
}

resource "hcloud_server" "platform" {
  name         = "platform"
  image        = "ubuntu-24.04"
  server_type  = var.server_type
  location     = var.location
  ssh_keys     = [hcloud_ssh_key.admin.id]
  firewall_ids = [hcloud_firewall.closed.id]
  user_data    = templatefile("${path.module}/cloud-init.yaml.tftpl", { tailscale_auth_key = var.tailscale_auth_key })

  # GitHub has no IPv6, so the server needs an IPv4 address too. Hetzner deletes both addresses with the server.
  public_net {
    ipv4_enabled = true
    ipv6_enabled = true
  }
}

output "ssh_host" {
  description = "The server's name on your Tailscale network."
  value       = hcloud_server.platform.name
}
