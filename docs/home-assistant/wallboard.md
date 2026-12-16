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
| `text.wallboard_kitchen_browser_address` | The page the browser shows. Setting it closes Browse and starts the dashboard browser again on that page, which closes anything opened from the last one. Empty returns to the dashboard. Its state is the page asked for, or the dashboard's address when none was. |
| `select.wallboard_kitchen_showing` | Showing: `Browser` or `TV`. TV starts Kodi and brings it to the front, full screen, with no bar; Browser quits Kodi. It is a mode, not a power state: the screen may be on or off in either. Its state follows the bar's TV button and Kodi's Exit too. |
| `switch.wallboard_kitchen_keyboard` | The on-screen keyboard shown or hidden. Its state follows the bar's Keyboard button too. Nothing shows it when a text field is tapped. |

## Reported

| Entity | Meaning |
|---|---|
| `sensor.wallboard_kitchen_since_last_touch` | Seconds since a finger last touched the screen. |

Values are published every five seconds, so a change made on the Wallboard
reaches Home Assistant within that.

## The bar

A bar along the bottom of the screen, always in sight: no window, and no
page, can go full screen over it.

| Button | Does |
|---|---|
| Home | Back to the dashboard, from anywhere: closes Browse and forgets any page Browser address set. |
| Browse | A second browser, with an address bar, filling the screen above the bar, for typing any address. What it visits is forgotten when it closes, however it closes. |
| Keyboard | Shows or hides the on-screen keyboard. |
| TV | Showing TV: Kodi, full screen. Kodi's Exit comes back to the browser. |

Home and Browse are both Showing Browser: they change which page is in front,
not whether the Wallboard is a television.

## What the Wallboard does on its own

- **A touch always wakes the screen.** The waking touch is not passed on: it
  turns the screen on and nothing else. The next touch works as usual.
- **The fallback**, only while the agent has no connection to the broker:
  the Wallboard goes Home, whatever it was showing, and the screen turns off
  after 15 minutes without a touch. While Showing is TV it waits until Kodi is
  exited. Once the agent reconnects, Home Assistant decides again.
- **Kodi quits after 15 minutes with nothing playing**, which returns
  Showing to Browser.
- **Kodi's Exit can take up to 10 seconds** to bring the dashboard back.
- **A session restart or a reboot** returns the browser to the dashboard.

## Availability

Every entity is unavailable while the agent is not connected: the Wallboard
is off, restarting, or cannot reach the broker. That is the whole of its
monitoring (ADR 0028), and nothing should alert on it. The dashboard
repository's rules must not turn the screen off while Viewing.
