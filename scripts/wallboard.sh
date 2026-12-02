#!/usr/bin/env bash
# Install and apply the kitchen's Wallboard (ADR 0027).
#
#   scripts/wallboard.sh install <installer-address>
#       Wipe the Wallboard's disk and install it from the NixOS installer.
#   scripts/wallboard.sh apply
#       Copy the declaration to the Wallboard and rebuild there. Its Named
#       Values are Riar's to deliver: uv run riar apply --room kitchen.
#
# The controller needs only ssh: the Wallboard does every Nix step itself.
# See docs/operations/install-the-wallboard.md.
set -euo pipefail

cd "$(dirname "$0")/.."

HOST=wallboard-kitchen
IDENTITY="${HOME}/.ssh/coreelec_admin_ed25519"
DISKO=github:nix-community/disko/v1.13.0
NIX='nix --extra-experimental-features "nix-command flakes"'

remote() { # known-hosts file, address, command...
  local known=$1 address=$2
  shift 2
  ssh -o IdentitiesOnly=yes -i "$IDENTITY" \
    -o "UserKnownHostsFile=${known}" -o StrictHostKeyChecking=accept-new \
    "root@${address}" "$@"
}

copy_declaration() { # known-hosts file, address, directory
  # ustar carries no extended attributes, which every tar reads the same way.
  COPYFILE_DISABLE=1 tar --format=ustar -C nixos -cf - --exclude .DS_Store . |
    remote "$1" "$2" "rm -rf '$3' && mkdir -p '$3' && tar -xf - -C '$3'"
}

install() {
  local address=$1
  # The installer's host key dies with it, so it is never remembered.
  known=$(mktemp)
  trap 'rm -f "$known"' EXIT

  if ! remote "$known" "$address" true 2>/dev/null; then
    echo "Authorizing the administrator key on the installer: enter the password you set with passwd."
    ssh -o "UserKnownHostsFile=${known}" -o StrictHostKeyChecking=accept-new \
      -o PubkeyAuthentication=no "nixos@${address}" \
      "sudo install -d -m 0700 /root/.ssh && echo '$(cat "${IDENTITY}.pub")' | sudo tee -a /root/.ssh/authorized_keys >/dev/null"
  fi

  copy_declaration "$known" "$address" /tmp/wallboard
  if [[ ! -f nixos/flake.lock ]]; then
    remote "$known" "$address" "cd /tmp/wallboard && ${NIX} flake lock"
    remote "$known" "$address" "cat /tmp/wallboard/flake.lock" >nixos/flake.lock
    echo "Wrote nixos/flake.lock: commit it."
  fi

  echo "Wiping and partitioning the Wallboard's disk."
  remote "$known" "$address" "${NIX} run ${DISKO} -- --mode destroy,format,mount --yes-wipe-all-disks --flake /tmp/wallboard#${HOST}"
  remote "$known" "$address" "nixos-install --flake /tmp/wallboard#${HOST} --no-root-passwd --no-channel-copy"
  echo "Installed. Remove the USB stick, then: ssh root@${address} reboot"
  echo "Once it is up, run: uv run riar apply --room kitchen"
}

apply() {
  local known="${HOME}/.ssh/known_hosts"
  copy_declaration "$known" "$HOST" /etc/nixos
  remote "$known" "$HOST" "nixos-rebuild switch --flake /etc/nixos#${HOST}"
}

case "${1:-}" in
  install) [[ $# -eq 2 ]] || { echo "usage: $0 install <installer-address>" >&2; exit 2; }; install "$2" ;;
  apply) apply ;;
  *) sed -n '2,11p' "$0" >&2; exit 2 ;;
esac
