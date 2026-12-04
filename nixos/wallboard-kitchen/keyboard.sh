#!/usr/bin/env bash
# wallboard-keyboard show | hide | toggle | state
#
# The on-screen keyboard is wvkbd, which shows and hides on a signal and
# cannot be asked which it is doing. This command is the only thing that
# signals it, and records which it last asked for; the keyboard's unit
# clears the record as it starts, hidden.
set -euo pipefail

shown="${XDG_RUNTIME_DIR}/wallboard-keyboard-shown"

case "${1:-}" in
  show)
    pkill -USR2 -x wvkbd-mobintl
    touch "$shown"
    ;;
  hide)
    pkill -USR1 -x wvkbd-mobintl
    rm -f "$shown"
    ;;
  toggle)
    if [[ -e $shown ]]; then "$0" hide; else "$0" show; fi
    ;;
  state)
    if [[ -e $shown ]]; then echo ON; else echo OFF; fi
    ;;
  *)
    echo "usage: wallboard-keyboard show | hide | toggle | state" >&2
    exit 2
    ;;
esac
