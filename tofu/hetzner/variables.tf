variable "state_passphrase" {
  description = "Encrypts the state. The README says how to read it from the Keychain."
  type        = string
  sensitive   = true
}

variable "ssh_public_key" {
  description = "The SSH public key that may sign in to the server."
  type        = string

  validation {
    condition     = startswith(var.ssh_public_key, "ssh-")
    error_message = "This must be a public key, which starts with ssh-."
  }
}

variable "tailscale_auth_key" {
  description = "A one-off Tailscale auth key. The server joins your Tailscale network with it on first boot."
  type        = string
  sensitive   = true

  # Without a key the server still starts and costs money, but nobody can reach it.
  validation {
    condition     = startswith(var.tailscale_auth_key, "tskey-auth-")
    error_message = "This must be a Tailscale auth key, which starts with tskey-auth-."
  }
}

variable "server_type" {
  description = "The server's size. It needs 8 GB of memory. Prices are at https://www.hetzner.com/cloud."
  type        = string
  default     = "cpx32"
}

variable "location" {
  description = "Where the server runs. nbg1 is Nuremberg, in the EU."
  type        = string
  default     = "nbg1"
}
