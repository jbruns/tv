#!/usr/bin/env bash
# wallboard-page home | show <address> | browse | target | state
#
# Which page the Wallboard shows. The dashboard browser is the Firefox the
# launcher keeps running on DASHBOARD_WORKSPACE, sway's first, in one tab.
# Home and Browser address send it to its page; nothing restarts it, so
# nothing goes black. Browse is a second Firefox, already started, waiting on
# BROWSE_WORKSPACE (wallboard-browse). The workspaces and window names come
# from the declaration.
#
#   home            the dashboard, from wherever the Wallboard is
#   show <address>  that page instead, brought to the front; empty is home.
#                   Home Assistant's Browser address control (ADR 0028).
#                   Over TV, the page covers Kodi, which keeps playing
#                   behind it, and home takes the page away and brings Kodi
#                   back to the front, still playing
#   browse          a browser for typing any address
#   target          the page the dashboard browser should show
#   state           the page asked for, or nothing for the dashboard
#
# home and show restart Browse's unit, which starts a fresh one out of sight,
# and close any window the dashboard browser opened besides its own, so
# nothing opened from the last page is left (ADR 0028).
set -euo pipefail

# The page asked for, empty for the dashboard, where the Bar watches it.
address="${XDG_RUNTIME_DIR}/${PAGE_ADDRESS}"
covered="${XDG_RUNTIME_DIR}/${TV_COVERED}"

# The dashboard's address is a Named Value, so no committed file holds it.
# Riar writes it into this document from .env (ADR 0027). The document is a
# shell_vars Settings Document and is read as data here, never sourced. A
# value is bare, single-quoted or double-quoted, and Riar double-quotes only
# a value holding a single quote and nothing bash would expand.
held=/var/lib/wallboard/wallboard.env

target() {
  local page
  page=$(cat "$address" 2>/dev/null || true)
  if [[ -z $page ]]; then
    page=$(sed -n 's/^WALLBOARD_DASHBOARD_URL=//p' "$held" 2>/dev/null)
    case $page in
      \'*\' | \"*\") page=${page:1:${#page}-2} ;;
    esac
  fi
  printf '%s' "${page:-about:blank}"
}

# Every window the dashboard browser has but its first. Links and popups open
# in its one tab (the declaration's Firefox preferences), but a page can
# still open a window now and then (Bugzilla 1663500).
close_extra_windows() {
  swaymsg -t get_tree |
    jq -r --arg app "$DASHBOARD_APP_ID" \
      '[.. | objects | select(.app_id? == $app) | .id] | sort | .[1:][]' |
    while read -r id; do
      swaymsg -q "[con_id=$id] kill"
    done
}

case "${1:-}" in
  home | show)
    if [[ $1 == show && -n ${2:-} ]]; then
      printf '%s' "$2" >"$address"
    else
      : >"$address"
    fi
    systemctl --user restart --no-block wallboard-browse.service
    close_extra_windows
    # Firefox's remote command line, to the running dashboard browser. With
    # none running, the launcher is about to start one on the same page; a
    # remote command then would start a second.
    if pgrep -f -- '/firefox --kiosk' >/dev/null; then
      firefox "$(target)" || true
    fi
    if [[ $1 == show && -n ${2:-} ]]; then
      # A page Home Assistant asks for is meant to be seen, even over TV: the
      # doorbell's camera page, while the channel plays on behind it.
      if [[ $(wallboard-showing state) == TV ]]; then
        touch "$covered"
      fi
      swaymsg -q workspace "$DASHBOARD_WORKSPACE"
    elif [[ -e $covered ]]; then
      # Whatever sends the browser home while a page covers TV, Home
      # Assistant, the bar's Home or the fallback, means the page is done
      # with. Left alone, the channel would play on behind the dashboard,
      # where no rule stops it.
      wallboard-showing tv
    elif [[ $(wallboard-showing state) != TV ]]; then
      swaymsg -q workspace "$DASHBOARD_WORKSPACE"
    fi
    ;;
  browse)
    swaymsg -q workspace "$BROWSE_WORKSPACE"
    ;;
  target)
    target
    ;;
  state)
    cat "$address" 2>/dev/null || true
    ;;
  *)
    echo "usage: wallboard-page home | show <address> | browse | target | state" >&2
    exit 2
    ;;
esac
