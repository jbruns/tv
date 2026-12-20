"""The Wallboard's own controls, as an LNXlink module (ADR 0028).

LNXlink's screen control knows only X11 and GNOME, and nothing in it replaces
the page a browser shows, drives an on-screen keyboard, or knows Showing.
This module adds those, and reports how long the screen has gone untouched.
Each is the session's own command (`wallboard-screen`, `wallboard-page`,
`wallboard-keyboard`, `wallboard-showing`, `wallboard-sound`,
`wallboard-appearance`, `wallboard-restart`) or a file in the session's
runtime directory.

Reboot and Power off start the two system units the Wallboard's NixOS
configuration lets this user start, not logind's own actions, which would
show in Kodi's power menu too. LNXlink's own restart and shutdown modules use
logind, so they stay off.
"""

from __future__ import annotations

import os
import subprocess
import time
from pathlib import Path
from typing import Any

# Touched by the watcher on every touch.
TOUCHED = Path(os.environ["XDG_RUNTIME_DIR"]) / "wallboard-touched"


def _run(*command: str) -> str:
    completed = subprocess.run(command, capture_output=True, text=True, check=False)
    return completed.stdout.strip()


class Addon:
    """Screen, Browser address, Keyboard, Showing, Sound, Appearance, the last
    touch, and the maintenance buttons."""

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
            "Keyboard": {
                "type": "switch",
                "icon": "mdi:keyboard",
                "value_template": "{{ value_json.keyboard }}",
            },
            "Showing": {
                "type": "select",
                "icon": "mdi:television-guide",
                "options": ["Browser", "TV"],
                "value_template": "{{ value_json.showing }}",
            },
            # Takes effect the next time Showing becomes TV.
            "Sound": {
                "type": "select",
                "icon": "mdi:speaker",
                "options": ["Wallboard Speakers", "Room Speaker"],
                "value_template": "{{ value_json.sound }}",
            },
            "Appearance": {
                "type": "select",
                "icon": "mdi:theme-light-dark",
                "options": ["Light", "Dark"],
                "value_template": "{{ value_json.appearance }}",
            },
            "Since last touch": {
                "type": "sensor",
                "icon": "mdi:gesture-tap",
                "unit": "s",
                "device_class": "duration",
                "value_template": "{{ value_json.untouched }}",
            },
            "Restart": {"type": "button", "icon": "mdi:restart"},
            "Reboot": {"type": "button", "icon": "mdi:restart-alert"},
            "Power off": {"type": "button", "icon": "mdi:power"},
        }

    def get_info(self) -> dict[str, Any]:
        # The page asked for, or the dashboard when none was.
        address = _run("wallboard-page", "state") or os.environ.get(
            "WALLBOARD_DASHBOARD_URL", ""
        )
        try:
            untouched = round(time.time() - TOUCHED.stat().st_mtime)
        except FileNotFoundError:
            untouched = None
        return {
            "screen": _run("wallboard-screen", "state"),
            "address": address,
            "keyboard": _run("wallboard-keyboard", "state"),
            "showing": _run("wallboard-showing", "state"),
            "sound": _run("wallboard-sound", "state"),
            "appearance": _run("wallboard-appearance", "state"),
            "untouched": untouched,
        }

    def start_control(self, topic: list[str], data: str) -> None:
        on = data.upper() == "ON"
        if topic[1] == "screen":
            _run("wallboard-screen", "on" if on else "off")
        elif topic[1] == "keyboard":
            _run("wallboard-keyboard", "show" if on else "hide")
        elif topic[1] == "showing":
            _run("wallboard-showing", "tv" if data == "TV" else "browser")
        elif topic[1] == "sound":
            _run("wallboard-sound", "room" if data == "Room Speaker" else "wallboard")
        elif topic[1] == "appearance":
            _run("wallboard-appearance", "light" if data == "Light" else "dark")
        elif topic[1] == "browser_address":
            # Empty returns to the dashboard. Either way Browse closes and the
            # browser starts again, which closes whatever was opened from the
            # last page.
            _run("wallboard-page", "show", data.strip())
        elif topic[1] == "restart":
            # Not waited on: stopping Kodi can take its whole grace, and the
            # restart ends this agent with the session. Its output joins the
            # agent's in the journal.
            subprocess.Popen(["wallboard-restart"], start_new_session=True)
        elif topic[1] == "reboot":
            _run("systemctl", "start", "--no-block", "wallboard-reboot.service")
        elif topic[1] == "power_off":
            _run("systemctl", "start", "--no-block", "wallboard-poweroff.service")
