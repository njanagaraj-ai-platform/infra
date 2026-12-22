#!/bin/sh
# ansible.cfg names this script, so Ansible runs it for the vault password. The name must end in -client, and
# Ansible passes --vault-id, which this script ignores.
if [ "$(uname)" = Darwin ]; then
  pass=$(security find-generic-password -a "$USER" -s ai-platform-lab-vault -w)
else
  pass=$(secret-tool lookup service ai-platform-lab-vault account "$USER")
fi
# An empty password counts as missing too, so nothing gets encrypted with it.
if [ -z "$pass" ]; then
  echo "No vault password in your Keychain, or your keyring on Linux. The README says how to add one." >&2
  exit 1
fi
printf '%s\n' "$pass"
