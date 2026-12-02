#!/usr/bin/env bash
# The Wallboard's touch watcher. A touch always wakes the screen (ADR 0028),
# and every touch is recorded for the time-since-last-touch the agent
# reports and the fallback reads.
#
# It reads the overlay through libinput directly, beside sway rather than
# through it, so it sees the waking touch that sway is ignoring.
set -euo pipefail

touched="${XDG_RUNTIME_DIR}/wallboard-touched"
touch "$touched"
waking=

# Line-buffered: a piped libinput would otherwise hold a touch back.
stdbuf -oL libinput debug-events | while read -r _ event _; do
  case $event in
    TOUCH_DOWN)
      touch "$touched"
      if [[ -z $waking && $(wallboard-screen state) == OFF ]]; then
        wallboard-screen wake
        waking=1
      fi
      ;;
    TOUCH_UP)
      if [[ -n $waking ]]; then
        swaymsg -q 'input type:touch events enabled'
        waking=
      fi
      ;;
  esac
done
