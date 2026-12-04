#!/usr/bin/env bash
# The one rule the Wallboard holds (ADR 0028): while the agent has lost its
# connection, show the dashboard, and turn the screen off after 15 minutes
# without a touch. While it is connected, Home Assistant decides. While
# Showing is TV it does nothing: nobody touches the screen to watch, and the
# screen never goes off while Viewing (ADR 0028). After Exit, a connection
# still lost sends the browser home.
#
# The agent is the only thing here that talks to the broker's port, so an
# established connection to it is the agent's. That holds while the broker
# has a port of its own, as 1883 is: one the browser also used would not do.
set -euo pipefail

touched="${XDG_RUNTIME_DIR}/wallboard-touched"
untouched_limit=900

connected=1

while sleep 30; do
  if [[ -n $(ss -Htn state established "( dport = :${LNXLINK_MQTT_PORT:-1883} )") ]]; then
    connected=1
    continue
  fi
  [[ $(wallboard-showing state) == TV ]] && continue
  # Once per loss: back to the dashboard, from a page Home Assistant asked
  # for, one tapped through to, or Browse.
  if [[ -n $connected ]]; then
    connected=
    wallboard-page home
  fi
  [[ -e $touched ]] || continue
  untouched=$(($(date +%s) - $(stat -c %Y "$touched")))
  if ((untouched >= untouched_limit)) && [[ $(wallboard-screen state) == ON ]]; then
    wallboard-screen off
  fi
done
