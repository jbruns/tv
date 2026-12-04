#!/usr/bin/env bash
# wallboard-page home | show <address> | browse | state
#
# Which page the Wallboard shows. The dashboard browser is the Firefox the
# launcher keeps running on DASHBOARD_WORKSPACE, sway's first; it opens the
# address in the session's runtime directory if there is one, and the
# dashboard otherwise. Browse is a second Firefox, with an address bar and a
# profile thrown away when it closes, on BROWSE_WORKSPACE so it has the whole
# screen above the bar. The workspaces come from the declaration.
#
#   home            the dashboard, from wherever the Wallboard is
#   show <address>  that page instead; empty is home. Home Assistant's
#                   Browser address control (ADR 0028)
#   browse          a browser for typing any address
#   state           the page asked for, or nothing for the dashboard
#
# home and show close Browse, and start the dashboard browser again, which
# closes anything opened from the last page.
set -euo pipefail

address="${XDG_RUNTIME_DIR}/wallboard-address"
browse_profile="${XDG_RUNTIME_DIR}/wallboard-browse"
browse_name=wallboard-browse
browse_process="--name $browse_name"

case "${1:-}" in
  home | show)
    if [[ $1 == show && -n ${2:-} ]]; then
      printf '%s' "$2" >"$address"
    else
      rm -f "$address"
    fi
    # Browse cleans up after itself as it exits.
    pkill -f -- "$browse_process" || true
    pkill -f -- 'firefox --kiosk' || true
    ;;
  browse)
    swaymsg -q workspace "$BROWSE_WORKSPACE"
    if ! pgrep -f -- "$browse_process" >/dev/null; then
      # However Browse closes, Home's button or its own last tab, what it
      # visited goes with it, and the dashboard comes back to the front.
      (
        mkdir -p "$browse_profile"
        firefox --name "$browse_name" --no-remote --profile "$browse_profile" about:blank \
          >/dev/null 2>&1 || true
        rm -rf "$browse_profile"
        swaymsg -q workspace "$DASHBOARD_WORKSPACE"
      ) &
    fi
    ;;
  state)
    cat "$address" 2>/dev/null || true
    ;;
  *)
    echo "usage: wallboard-page home | show <address> | browse | state" >&2
    exit 2
    ;;
esac
