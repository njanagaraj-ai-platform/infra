# Runs with a fake Hetzner, so it needs no account and creates nothing.
mock_provider "hcloud" {
  mock_resource "hcloud_ssh_key" {
    defaults = { id = "1" }
  }
  mock_resource "hcloud_firewall" {
    defaults = { id = "2" }
  }
  mock_resource "hcloud_server" {
    defaults = { id = "3" }
  }
}

variables {
  ssh_public_key     = "ssh-ed25519 AAAA alice@example.com"
  tailscale_auth_key = "tskey-auth-example"
}

run "nothing_is_open_to_the_internet" {
  assert {
    condition     = length(hcloud_firewall.closed.rule) == 0
    error_message = "The firewall must have no rules, because each rule opens a port."
  }
  assert {
    condition     = contains(hcloud_server.platform.firewall_ids, 2)
    error_message = "The server must use the firewall."
  }
}

run "refuses_a_missing_tailscale_key" {
  command = plan
  variables {
    tailscale_auth_key = ""
  }
  expect_failures = [var.tailscale_auth_key]
}

run "refuses_a_private_ssh_key" {
  command = plan
  variables {
    ssh_public_key = "-----BEGIN"
  }
  expect_failures = [var.ssh_public_key]
}
