#!/usr/bin/env bash
# wallboard-kodi: Kodi, with a bound on how long it may take to quit.
#
# This Kodi embeds Python 3.14, and with the theater's add-ons it can hang
# for good while quitting, after its settings are saved, waiting on add-on
# threads that never end. A Kodi quitting by itself, from Exit or when idle,
# has no stop job to time it out, so its frozen screen would stay in front.
# Once Kodi logs that it is stopping, it has QUIT_GRACE seconds to finish;
# then its whole unit is killed, and the unit's stop brings the dashboard
# back. A clean quit takes a few seconds.
set -euo pipefail

log="$KODI_DATA/temp/kodi.log"

(
  # Kodi moves the last run's log aside as it starts; -F follows the new one.
  grep -q -m1 "Stopping the application" < <(tail -n0 -F "$log" 2>/dev/null)
  sleep "$QUIT_GRACE"
  systemctl --user kill --signal=SIGKILL "$KODI_UNIT"
) &

# Kodi plays to PipeWire's default output, so Sound is made the default
# first, and holds for as long as Kodi runs (wallboard-sound).
wallboard-sound apply

exec kodi
