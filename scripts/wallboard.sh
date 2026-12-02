#!/usr/bin/env bash
# Install, apply and re-lock the kitchen's Wallboard (ADR 0027).
#
#   scripts/wallboard.sh install <installer-address>
#       Wipe the Wallboard's disk and install it from the NixOS installer.
#   scripts/wallboard.sh apply
#       Copy the declaration to the Wallboard, deliver its Named Values, and
#       rebuild there.
#   scripts/wallboard.sh lock
#       Move the declaration's pins to the newest commits on their branches,
#       resolved on the Wallboard, and bring flake.lock back here.
#
# The controller needs only ssh: the Wallboard does every Nix step itself.
# See docs/operations/install-the-wallboard.md.
set -euo pipefail

cd "$(dirname "$0")/.."

HOST=wallboard-kitchen
IDENTITY="${HOME}/.ssh/coreelec_admin_ed25519"
DISKO=github:nix-community/disko/v1.13.0
NIX='nix --extra-experimental-features "nix-command flakes"'

remote() { # address, command...
  local address=$1
  shift
  ssh -o IdentitiesOnly=yes -i "$IDENTITY" "${SSH_OPTIONS[@]}" "root@${address}" "$@"
}

copy_declaration() { # address, directory
  COPYFILE_DISABLE=1 tar --no-xattrs --no-mac-metadata -C nixos -cf - --exclude .DS_Store . |
    remote "$1" "rm -rf '$2' && mkdir -p '$2' && tar -xf - -C '$2'"
}

# A Named Value from .env, read by Riar's own strict reader and never printed.
named_value() {
  uv run --frozen --quiet python -c '
import sys
from pathlib import Path
from riar.env_file import read
value = read(Path(".env")).get(sys.argv[1], "")
if not value:
    sys.exit(f".env does not hold {sys.argv[1]}")
sys.stdout.write(value)
' "$1"
}

install() {
  local address=$1
  # The installer's host key dies with it, so it is never remembered.
  known=$(mktemp)
  trap 'rm -f "$known"' EXIT
  SSH_OPTIONS=(-o "UserKnownHostsFile=${known}" -o StrictHostKeyChecking=accept-new)

  if ! remote "$address" true 2>/dev/null; then
    echo "Authorizing the administrator key on the installer: enter the password you set with passwd."
    ssh -o "UserKnownHostsFile=${known}" -o StrictHostKeyChecking=accept-new \
      -o PubkeyAuthentication=no "nixos@${address}" \
      "sudo install -d -m 0700 /root/.ssh && echo '$(cat "${IDENTITY}.pub")' | sudo tee -a /root/.ssh/authorized_keys >/dev/null"
  fi

  copy_declaration "$address" /tmp/wallboard
  if [[ ! -f nixos/flake.lock ]]; then
    remote "$address" "cd /tmp/wallboard && ${NIX} flake lock"
    remote "$address" "cat /tmp/wallboard/flake.lock" >nixos/flake.lock
    echo "Wrote nixos/flake.lock: commit it."
  fi

  echo "Wiping and partitioning the Wallboard's disk."
  remote "$address" "${NIX} run ${DISKO} -- --mode destroy,format,mount --yes-wipe-all-disks --flake /tmp/wallboard#${HOST}"
  remote "$address" "nixos-install --flake /tmp/wallboard#${HOST} --no-root-passwd --no-channel-copy"
  echo "Installed. Remove the USB stick, then: ssh root@${address} reboot"
  echo "Once it is up, run: scripts/wallboard.sh apply"
}

apply() {
  SSH_OPTIONS=(-o StrictHostKeyChecking=accept-new)
  local url
  url=$(named_value WALLBOARD_DASHBOARD_URL)
  copy_declaration "$HOST" /etc/nixos
  # The browser reads the address only as it starts, so a changed address
  # restarts it; the session's loop brings it straight back.
  # shellcheck disable=SC2016 # expanded on the Wallboard, not here
  printf '%s' "$url" | remote "$HOST" '
    set -e
    held=/var/lib/wallboard/dashboard-url
    install -d -m 0750 -o wallboard -g users /var/lib/wallboard
    install -m 0600 -o wallboard -g users /dev/stdin "$held.new"
    if cmp -s "$held.new" "$held"; then
      rm "$held.new"
    else
      mv "$held.new" "$held"
      pkill -u wallboard -f -- "firefox --kiosk" || true
    fi'
  remote "$HOST" "nixos-rebuild switch --flake /etc/nixos#${HOST}"
}

lock() {
  SSH_OPTIONS=(-o StrictHostKeyChecking=accept-new)
  copy_declaration "$HOST" /tmp/wallboard-lock
  remote "$HOST" "cd /tmp/wallboard-lock && nix flake update"
  remote "$HOST" "cat /tmp/wallboard-lock/flake.lock" >nixos/flake.lock
  git diff --stat -- nixos/flake.lock
}

case "${1:-}" in
  install) [[ $# -eq 2 ]] || { echo "usage: $0 install <installer-address>" >&2; exit 2; }; install "$2" ;;
  apply) apply ;;
  lock) lock ;;
  *) sed -n '2,13p' "$0" >&2; exit 2 ;;
esac
