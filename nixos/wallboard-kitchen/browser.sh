#!/usr/bin/env bash
# The Wallboard's dashboard browser: the dashboard, above the bar, brought
# back if it ever exits, because nobody in the kitchen can bring it back
# otherwise.
#
# It shows the page Home Assistant last set through the agent's Browser
# address control, if any, kept in the session's runtime directory so it ends
# with the session. Otherwise it shows the dashboard.
#
# The dashboard's address is a Named Value, so no committed file holds it.
# Riar writes it into this document from .env (ADR 0027). The document is a
# shell_vars Settings Document and is read as data here, never sourced. A
# value is bare, single-quoted or double-quoted, and Riar double-quotes only
# a value holding a single quote and nothing bash would expand.
held=/var/lib/wallboard/wallboard.env
asked="${XDG_RUNTIME_DIR}/wallboard-address"

while true; do
  if ! address=$(cat "$asked" 2>/dev/null); then
    address=$(sed -n 's/^WALLBOARD_DASHBOARD_URL=//p' "$held" 2>/dev/null)
    case $address in
      \'*\' | \"*\") address=${address:1:${#address}-2} ;;
    esac
  fi
  firefox --kiosk "${address:-about:blank}"
  sleep 2
done
