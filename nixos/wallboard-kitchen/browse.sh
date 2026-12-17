#!/usr/bin/env bash
# wallboard-browse: Browse, started before it is asked for.
#
# A Firefox with an address bar, on a profile thrown away when it closes,
# waiting on BROWSE_WORKSPACE, out of sight until the bar's Browse brings
# that workspace to the front. Home restarts its unit (wallboard-page),
# which starts the next one at once, so Browse never waits for Firefox to
# start and what it visited goes with it.
set -euo pipefail

profile="${XDG_RUNTIME_DIR}/wallboard-browse"

# A run killed outright leaves its profile behind; the next starts clean.
rm -rf "$profile"
mkdir -p "$profile"
# Firefox's own tabs and popups, in place of the dashboard browser's single
# tab (the declaration's Firefox preferences): sign-ins that open a popup
# work here.
cat >"$profile/user.js" <<'PREFS'
user_pref("browser.link.open_newwindow", 3);
user_pref("browser.link.open_newwindow.restriction", 2);
user_pref("browser.link.open_newwindow.override.external", -1);
PREFS
firefox --name "$BROWSE_APP_ID" --no-remote --profile "$profile" about:blank \
  >/dev/null 2>&1 || true
rm -rf "$profile"

# Closed from its own last tab while in front: back to the dashboard.
if [[ $(swaymsg -t get_workspaces | jq -r '.[] | select(.focused) | .name') == "$BROWSE_WORKSPACE" ]]; then
  swaymsg -q workspace "$DASHBOARD_WORKSPACE"
fi
