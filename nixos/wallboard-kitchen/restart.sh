#!/usr/bin/env bash
# wallboard-restart
#
# Restarts the Wallboard's session: sway, and with it the Bar, the browser,
# the agent and Kodi. greetd starts sway again whenever it exits, and the
# new session comes back on the dashboard. The Drawer's Restart and Home
# Assistant's Restart button both run this.
#
# Kodi is stopped first, and waited on. The new session restarts the
# session's target, which would restart a Kodi still running and leave it
# behind the new browser. Its stop brings the dashboard to the front as
# usual, so nothing is left on TV meanwhile. A stop that fails, a Kodi
# killed after its grace among them, still restarts: ending the session ends
# whatever is left of Kodi.
set -euo pipefail

systemctl --user stop "$KODI_UNIT" || true
swaymsg exit
