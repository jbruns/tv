#!/usr/bin/env bash
# Keeps every window but Kodi's (KODI_APP_ID) out of full screen, so the bar stays in sight
# and Home is always one touch away. Kodi is full screen by design: Showing
# TV has no bar. Firefox's --kiosk asks for full screen as it
# starts, and so can any page, a video for one. Sway's for_window rules run
# before that request, so this answers each request as it comes.
set -euo pipefail

# Whatever went full screen before this started listening, once it is.
(sleep 1 && swaymsg -q "[app_id=\"^(?!$KODI_APP_ID\$)\"] fullscreen disable") &

swaymsg -m -t subscribe '["window"]' |
  jq --unbuffered -r --arg kodi "$KODI_APP_ID" \
    'select(.container.fullscreen_mode == 1 and .container.app_id != $kodi) | .container.id' |
  while read -r id; do
    swaymsg -q "[con_id=$id] fullscreen disable"
  done
