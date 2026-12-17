#!/usr/bin/env bash
# wallboard-keyboard show | hide | toggle | state
#
# The on-screen keyboard is wvkbd, which shows and hides on a signal and
# cannot be asked which it is doing. This command is the only thing that
# signals it, and records which it last asked for, ON or OFF, where the Bar
# watches; the keyboard's unit records OFF as it starts, hidden.
set -euo pipefail

up="${XDG_RUNTIME_DIR}/${KEYBOARD_UP}"

is_up() { [[ $(cat "$up" 2>/dev/null) == ON ]]; }

case "${1:-}" in
  show)
    pkill -USR2 -x wvkbd-mobintl
    echo ON >"$up"
    ;;
  hide)
    pkill -USR1 -x wvkbd-mobintl
    echo OFF >"$up"
    ;;
  toggle)
    if is_up; then "$0" hide; else "$0" show; fi
    ;;
  state)
    if is_up; then echo ON; else echo OFF; fi
    ;;
  *)
    echo "usage: wallboard-keyboard show | hide | toggle | state" >&2
    exit 2
    ;;
esac
