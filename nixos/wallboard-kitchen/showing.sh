#!/usr/bin/env bash
# wallboard-showing tv | browser | state
#
# Showing: which of the two the Wallboard has in front, Browser or TV. It is
# a mode, not a power state (CONTEXT.md). Kodi lives on TV_WORKSPACE, where
# sway puts it whenever it starts, so a Riar Run can start it behind the
# browser and the dashboard stays in front (ADR 0027). The workspaces come
# from the declaration.
#
#   tv       start Kodi if it is not running, and bring it to the front
#   browser  if TV is in front, quit Kodi and bring the dashboard back. A
#            Kodi running behind is left alone. Kodi's unit runs this as it
#            stops, so Kodi's own Exit comes back here too
#   state    TV while Kodi is running in front, Browser otherwise
set -euo pipefail

kodi=wallboard-kodi.service

tv_in_front() {
  [[ $(swaymsg -t get_workspaces | jq -r '.[] | select(.focused) | .name') == "$TV_WORKSPACE" ]]
}

case "${1:-}" in
  tv)
    # Waits for Kodi to start. A tap while a slow stop is still finishing
    # waits on it, and may need a second tap.
    systemctl --user start "$kodi"
    swaymsg -q workspace "$TV_WORKSPACE"
    ;;
  browser)
    if tv_in_front; then
      # Without waiting: this runs inside Kodi's own stop, which a waiting
      # stop would wait on forever.
      systemctl --user stop --no-block "$kodi"
      swaymsg -q workspace "$DASHBOARD_WORKSPACE"
    fi
    ;;
  state)
    if systemctl --user is-active --quiet "$kodi" && tv_in_front; then
      echo TV
    else
      echo Browser
    fi
    ;;
  *)
    echo "usage: wallboard-showing tv | browser | state" >&2
    exit 2
    ;;
esac
