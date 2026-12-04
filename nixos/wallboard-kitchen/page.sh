#!/usr/bin/env bash
# wallboard-page home | show <address> | browse
#
# Which page the Wallboard shows. The dashboard browser is the kiosk window
# the launcher keeps running; it opens the address in the session's runtime
# directory if there is one, and the dashboard otherwise. Browse is a second
# Firefox, with an address bar and a profile thrown away when it closes, on a
# workspace of its own so it has the whole screen above the bar.
#
#   home            the dashboard, from wherever the Wallboard is
#   show <address>  that page instead; empty is home. Home Assistant's
#                   Browser address control (ADR 0028)
#   browse          a browser for typing any address
#
# home and show close Browse, and start the dashboard browser again, which
# closes anything opened from the last page.
set -euo pipefail

address="${XDG_RUNTIME_DIR}/wallboard-address"
browse="${XDG_RUNTIME_DIR}/wallboard-browse"

close_browse() {
  pkill -f -- "--name wallboard-browse" || true
  rm -rf "$browse"
  swaymsg -q workspace 1
}

restart_dashboard() {
  pkill -f -- 'firefox --kiosk' || true
}

case "${1:-}" in
  home)
    rm -f "$address"
    close_browse
    restart_dashboard
    ;;
  show)
    if [[ -n ${2:-} ]]; then
      printf '%s' "$2" >"$address"
    else
      rm -f "$address"
    fi
    close_browse
    restart_dashboard
    ;;
  browse)
    swaymsg -q workspace 2
    if ! pgrep -f -- "--name wallboard-browse" >/dev/null; then
      mkdir -p "$browse"
      firefox --name wallboard-browse --no-remote --profile "$browse" about:blank \
        >/dev/null 2>&1 &
    fi
    ;;
  *)
    echo "usage: wallboard-page home | show <address> | browse" >&2
    exit 2
    ;;
esac
