#!/usr/bin/env bash
# wallboard-appearance light | dark | state
#
# Appearance: whether the Wallboard's screen is Light or Dark (CONTEXT.md).
# Home Assistant chooses it through the agent. It is recorded, Light or
# Dark, where the Bar watches, and set as the session's colour scheme, which
# the desktop portal hands to both browsers.
# Firefox restyles open pages from it, and the dashboard follows them.
set -euo pipefail

record="${XDG_RUNTIME_DIR}/${LIGHT_OR_DARK}"

set_to() {
  echo "$1" >"$record"
  dconf write /org/gnome/desktop/interface/color-scheme "'prefer-${1,,}'"
}

case "${1:-}" in
  light)
    set_to Light
    ;;
  dark)
    set_to Dark
    ;;
  state)
    if [[ $(cat "$record" 2>/dev/null) == Light ]]; then echo Light; else echo Dark; fi
    ;;
  *)
    echo "usage: wallboard-appearance light | dark | state" >&2
    exit 2
    ;;
esac
