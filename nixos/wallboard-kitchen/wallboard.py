"""The Wallboard's own controls, as an LNXlink module (ADR 0028).

LNXlink's screen control knows only X11 and GNOME, and nothing in it replaces
the page a browser shows. This module adds both, and reports how long the
screen has gone untouched. Each value comes from the session: sway for the
screen, and two files in the session's runtime directory, which the touch
watcher and this module keep.
"""

from __future__ import annotations

import os
import subprocess
import time
from pathlib import Path
from typing import Any

RUNTIME = Path(os.environ.get("XDG_RUNTIME_DIR", "/run/user/1000"))
# The page Home Assistant asked for. Without it, the dashboard.
ADDRESS = RUNTIME / "wallboard-address"
# Touched by the watcher on every touch.
TOUCHED = RUNTIME / "wallboard-touched"


def _screen(command: str) -> str:
    completed = subprocess.run(
        ["wallboard-screen", command],
        capture_output=True,
        text=True,
        timeout=5,
        check=False,
    )
    return completed.stdout.strip()


class Addon:
    """Screen, Browser address, and the time since the last touch."""

    def __init__(self, lnxlink: Any) -> None:
        self.name = "Wallboard"

    def exposed_controls(self) -> dict[str, dict[str, Any]]:
        return {
            "Screen": {
                "type": "switch",
                "icon": "mdi:monitor",
                "value_template": "{{ value_json.screen }}",
            },
            "Browser address": {
                "type": "text",
                "icon": "mdi:web",
                "value_template": "{{ value_json.address }}",
            },
            "Since last touch": {
                "type": "sensor",
                "icon": "mdi:gesture-tap",
                "unit": "s",
                "device_class": "duration",
                "value_template": "{{ value_json.untouched }}",
            },
        }

    def get_info(self) -> dict[str, Any]:
        try:
            address = ADDRESS.read_text(encoding="utf-8")
        except FileNotFoundError:
            address = os.environ.get("WALLBOARD_DASHBOARD_URL", "")
        try:
            untouched = round(time.time() - TOUCHED.stat().st_mtime)
        except FileNotFoundError:
            untouched = None
        return {
            "screen": _screen("state"),
            "address": address,
            "untouched": untouched,
        }

    def start_control(self, topic: list[str], data: str) -> None:
        if topic[1] == "screen":
            _screen("on" if data.upper() == "ON" else "off")
        elif topic[1] == "browser_address":
            # Empty returns to the dashboard. Either way the browser starts
            # again, which closes whatever was opened from the last page.
            if data.strip():
                ADDRESS.write_text(data.strip(), encoding="utf-8")
            else:
                ADDRESS.unlink(missing_ok=True)
            subprocess.run(
                ["pkill", "-f", "--", "firefox --kiosk"], check=False, timeout=5
            )
