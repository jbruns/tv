#!/usr/bin/env bash
# The one rule the Wallboard holds (ADR 0028): while the agent has lost its
# connection, show the dashboard, and turn the screen off after 15 minutes
# without a touch. While it is connected, Home Assistant decides.
#
# The agent is the only thing here that talks to the broker, so an
# established connection to the broker's port is the agent's.
set -euo pipefail

address="${XDG_RUNTIME_DIR}/wallboard-address"
touched="${XDG_RUNTIME_DIR}/wallboard-touched"
untouched_limit=900

while sleep 30; do
  if [[ -n $(ss -Htn state established "( dport = :${LNXLINK_MQTT_PORT:-1883} )") ]]; then
    continue
  fi
  if [[ -e $address ]]; then
    rm -f "$address"
    pkill -f -- 'firefox --kiosk' || true
  fi
  [[ -e $touched ]] || continue
  untouched=$(($(date +%s) - $(stat -c %Y "$touched")))
  if ((untouched >= untouched_limit)) && [[ $(wallboard-screen state) == ON ]]; then
    wallboard-screen off
  fi
done
