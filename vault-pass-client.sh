#!/bin/sh
# Ansible runs this to get the vault password, because ansible.cfg names it. The name must end in -client:
# https://docs.ansible.com/ansible/latest/vault_guide/vault_managing_passwords.html
# Ansible passes --vault-id, which this script doesn't need.
if ! security find-generic-password -a "$USER" -s ai-platform-lab-vault -w; then
  echo "No vault password in your Keychain. The README's 'Run it locally' section says how to add one." >&2
  exit 1
fi
