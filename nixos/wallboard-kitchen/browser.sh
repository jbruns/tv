#!/usr/bin/env bash
# The Wallboard's dashboard browser: the dashboard, above the bar, brought
# back if it ever exits, because nobody in the kitchen can bring it back
# otherwise. It starts on the page wallboard-page names: the one Home
# Assistant last set through the agent's Browser address control, or the
# dashboard. After that, wallboard-page sends it where it should go.

# A Firefox killed while it is still starting counts as a crash on startup.
# A few in a row, and Firefox asks about Troubleshoot Mode over the
# dashboard instead of showing it. Firefox decides that before it reads its
# policies, so only its environment turns the question off.
export MOZ_DISABLE_AUTO_SAFE_MODE=1

while true; do
  firefox --kiosk "$(wallboard-page target)" || true
  sleep 2
done
