#!/usr/bin/env bash
# The one rule the Wallboard holds (ADR 0028): while the agent has lost its
# connection, show the dashboard, and turn the screen off after 15 minutes
# without a touch. While it is connected, Home Assistant decides.
#
# The agent is the only thing here that talks to the broker's port, so an
# established connection to it is the agent's. That holds while the broker
# has a port of its own, as 1883 is: one the browser also used would not do.
set -euo pipefail

address="${XDG_RUNTIME_DIR}/wallboard-address"
touched="${XDG_RUNTIME_DIR}/wallboard-touched"
untouched_limit=900

connected=1

while sleep 30; do
  if [[ -n $(ss -Htn state established "( dport = :${LNXLINK_MQTT_PORT:-1883} )") ]]; then
    connected=1
    continue
  fi
  # Once per loss: back to the dashboard, from a page Home Assistant asked
  # for or one tapped through to.
  if [[ -n $connected ]]; then
    connected=
    rm -f "$address"
    pkill -f -- 'firefox --kiosk' || true
  fi
  [[ -e $touched ]] || continue
  untouched=$(($(date +%s) - $(stat -c %Y "$touched")))
  if ((untouched >= untouched_limit)) && [[ $(wallboard-screen state) == ON ]]; then
    wallboard-screen off
  fi
done
