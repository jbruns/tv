#!/usr/bin/env bash
# The Wallboard's browser: the dashboard, full screen, brought back if it
# ever exits, because nobody in the kitchen can bring it back otherwise.
#
# The dashboard's address is a Named Value, so no committed file holds it.
# Riar writes it into this document from .env (ADR 0027). The document is a
# shell_vars Settings Document and is read as data here, never sourced. A
# value is bare, single-quoted or double-quoted, and Riar double-quotes only
# a value holding a single quote and nothing bash would expand.
held=/var/lib/wallboard/wallboard.env

while true; do
  address=$(sed -n 's/^WALLBOARD_DASHBOARD_URL=//p' "$held" 2>/dev/null)
  case $address in
    \'*\' | \"*\") address=${address:1:${#address}-2} ;;
  esac
  firefox --kiosk "${address:-about:blank}"
  sleep 2
done
