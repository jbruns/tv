#!/usr/bin/env bash
# Keeps every window out of full screen, so the bar stays in sight and Home
# is always one touch away. Firefox's --kiosk asks for full screen as it
# starts, and so can any page, a video for one. Sway's for_window rules run
# before that request, so this answers each request as it comes.
set -euo pipefail

# Whatever went full screen before this started listening, once it is.
(sleep 1 && swaymsg -q '[app_id=.] fullscreen disable') &

swaymsg -m -t subscribe '["window"]' |
  jq --unbuffered -r 'select(.container.fullscreen_mode == 1) | .container.id' |
  while read -r id; do
    swaymsg -q "[con_id=$id] fullscreen disable"
  done
