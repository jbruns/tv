# The Wallboard in Home Assistant

The kitchen's Wallboard exposes controls and reports state over MQTT, and
decides nothing about when
([ADR 0028](../adr/0028-the-wallboard-holds-no-policy.md)). This page is the
contract the dashboard repository builds on: what each entity means, and
what the Wallboard does on its own.

The agent is [LNXlink](https://github.com/bkbilly/lnxlink), which announces
itself through MQTT discovery as the device `wallboard-kitchen`. Its topics
start `lnxlink/wallboard-kitchen/`.

## Controls

| Entity | Meaning |
|---|---|
| `switch.wallboard_kitchen_screen` | The screen on or off. Off powers the screen down; the page stays where it was. Its state follows the screen, whoever changed it: Home Assistant, a touch, or the fallback. |
| `number.wallboard_kitchen_brightness_acr_eb321hqu_c_14200135e3e00` | The screen's own brightness, 0 to 100, set over DDC/CI. LNXlink names it after the monitor's model and serial number, so a replacement monitor brings a new entity. |
| `text.wallboard_kitchen_browser_address` | The page the browser shows. Setting it starts the browser again on that page, which closes anything opened from the last one. Empty returns to the dashboard. Its state is the page asked for, or the dashboard's address when none was. |

## Reported

| Entity | Meaning |
|---|---|
| `sensor.wallboard_kitchen_since_last_touch` | Seconds since a finger last touched the screen. |

Values are published every five seconds, so a change made on the Wallboard
reaches Home Assistant within that.

## What the Wallboard does on its own

- **A touch always wakes the screen.** The waking touch is not passed on: it
  turns the screen on and nothing else. The next touch works as usual.
- **The fallback**, only while the agent has no connection to the broker:
  the browser returns to the dashboard, whatever it was showing, and the screen turns off after 15
  minutes without a touch. Once the agent reconnects, Home Assistant decides
  again.
- **A session restart or a reboot** returns the browser to the dashboard.

## Availability

Every entity is unavailable while the agent is not connected: the Wallboard
is off, restarting, or cannot reach the broker. That is the whole of its
monitoring (ADR 0028), and nothing should alert on it. The dashboard
repository's rules must not turn the screen off while Viewing.
