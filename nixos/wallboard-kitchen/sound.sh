#!/usr/bin/env bash
# wallboard-sound room | wallboard | state | apply | release
#
# Sound: where TV sound plays, the Room Speaker or the Wallboard Speakers
# (CONTEXT.md). Home Assistant and the Drawer both set it, and the Bar
# watches it. It is kept in the session's runtime directory, so a reboot puts
# it back to the Wallboard Speakers, and it takes effect only as Kodi
# starts: Kodi plays to PipeWire's default output and never follows a change
# while it runs. Each Sound is a PipeWire sink the declaration names.
#
# Only TV follows Sound. Once Kodi stops, the default is the speakers' DAC
# itself, undelayed, so the browser's sound neither reaches the Room Speaker
# nor plays late.
#
#   room       Sound is the Room Speaker, from the next time TV starts
#   wallboard  Sound is the Wallboard Speakers, likewise
#   state      Room Speaker or Wallboard Speakers
#   apply      make Sound's sink PipeWire's default output. Kodi's launcher
#              runs this before Kodi starts
#   release    make the DAC the default again. Kodi's unit runs this as it
#              stops
set -euo pipefail

chosen="${XDG_RUNTIME_DIR}/${SOUND}"

state() {
  if [[ $(cat "$chosen" 2>/dev/null) == "Room Speaker" ]]; then
    echo "Room Speaker"
  else
    echo "Wallboard Speakers"
  fi
}

default_output() { # sink
  pw-metadata -n default 0 default.configured.audio.sink \
    "{ \"name\": \"$1\" }" Spa:String:JSON >/dev/null
}

case "${1:-}" in
  room) echo "Room Speaker" >"$chosen" ;;
  wallboard) echo "Wallboard Speakers" >"$chosen" ;;
  state) state ;;
  apply)
    if [[ $(state) == "Room Speaker" ]]; then
      default_output "$ROOM_SPEAKER_SINK"
    else
      default_output "$WALLBOARD_SPEAKERS_SINK"
    fi
    ;;
  release) default_output "$USB_DAC" ;;
  *)
    echo "usage: wallboard-sound room | wallboard | state | apply | release" >&2
    exit 2
    ;;
esac
