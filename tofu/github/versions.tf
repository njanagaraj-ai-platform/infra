terraform {
  required_version = "~> 1.13.11"

  required_providers {
    github = {
      source  = "integrations/github"
      version = "6.13.0"
    }
  }

  # Encrypts the state and saved plans on disk. enforced stops OpenTofu from ever writing them in plain text.
  encryption {
    key_provider "pbkdf2" "keychain" {
      passphrase = var.state_passphrase
    }
    method "aes_gcm" "keychain" {
      keys = key_provider.pbkdf2.keychain
    }
    state {
      method   = method.aes_gcm.keychain
      enforced = true
    }
    plan {
      method   = method.aes_gcm.keychain
      enforced = true
    }
  }
}

variable "state_passphrase" {
  description = "Encrypts the state. The README says how to read it from the Keychain."
  type        = string
  sensitive   = true
}

# The token comes from GITHUB_TOKEN.
provider "github" {
  owner = "njanagaraj-ai-platform"
}
