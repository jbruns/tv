#!/usr/bin/env bash
# wallboard-screen on | off | state | wake | touch
#
# The screen is sway's output power. While it is off, sway ignores the touch
# overlay: the touch that wakes the screen must not also press whatever is
# under the finger. The touch watcher reads the overlay itself, so it still
# sees that touch: it wakes the screen, and gives touch back once the finger
# lifts.
set -euo pipefail

case "${1:-}" in
  on)
    swaymsg -q 'output * power on'
    swaymsg -q 'input type:touch events enabled'
    ;;
  wake) # The watcher's: power only, while the finger is still down.
    swaymsg -q 'output * power on'
    ;;
  touch) # The watcher's, once the finger lifts. If the screen went off
    # again meanwhile, touch stays off with it.
    if [[ $("$0" state) == ON ]]; then
      swaymsg -q 'input type:touch events enabled'
    fi
    ;;
  off)
    swaymsg -q 'input type:touch events disabled'
    swaymsg -q 'output * power off'
    ;;
  state)
    swaymsg -t get_outputs | jq -r 'if any(.[]; .power) then "ON" else "OFF" end'
    ;;
  *)
    echo "usage: wallboard-screen on | off | state | wake | touch" >&2
    exit 2
    ;;
esac
