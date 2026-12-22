#!/bin/sh
# ansible.cfg names this script, so Ansible runs it for the vault password. The name must end in -client, and
# Ansible passes --vault-id, which this script ignores.
if [ "$(uname)" = Darwin ]; then
  security find-generic-password -a "$USER" -s ai-platform-lab-vault -w && exit
else
  secret-tool lookup service ai-platform-lab-vault account "$USER" && exit
fi
echo "No vault password in your Keychain, or your keyring on Linux. The README says how to add one." >&2
exit 1
