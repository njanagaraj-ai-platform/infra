#!/bin/sh
# ansible.cfg names this script, so Ansible runs it for the vault password. The name must end in -client, and
# Ansible passes --vault-id, which this script ignores.
if ! security find-generic-password -a "$USER" -s ai-platform-lab-vault -w; then
  echo "No vault password in your Keychain. The README's 'Run it locally' section says how to add one." >&2
  exit 1
fi
