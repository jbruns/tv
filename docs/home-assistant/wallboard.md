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
| `text.wallboard_kitchen_browser_address` | The page the browser shows. Setting it closes Browse and any window opened from the last page, sends the dashboard browser to that page in its one tab, and brings it to the front, over TV too ([A page over TV](#a-page-over-tv)). Empty returns to the dashboard. Its state is the page asked for, or the dashboard's address when none was. |
| `select.wallboard_kitchen_showing` | Showing: `Browser` or `TV`. TV starts Kodi and brings it to the front, full screen, with no bar; Browser quits Kodi. It is a mode, not a power state: the screen may be on or off in either. Its state follows the bar's TV button and Kodi's Exit too. |
| `select.wallboard_kitchen_sound` | Sound: `Wallboard Speakers` or `Room Speaker`, where TV sound plays ([Sound](#sound)). A change takes effect the next time Showing becomes TV, never while Kodi plays. Its state follows the Drawer's Sound too. The Wallboard is on Wallboard Speakers until this is set, and again after a reboot; a session restart keeps it. |
| `select.wallboard_kitchen_appearance` | Appearance: `Light` or `Dark`. The Bar, the dashboard and pages in Browse that have a dark style follow within a few seconds, with nothing restarted. The Wallboard is Dark until this is set, and again after it restarts; the fallback leaves it alone. Which to choose, and when, is Home Assistant's: the time-of-day rule lives with the dashboard. |
| `switch.wallboard_kitchen_keyboard` | The on-screen keyboard shown or hidden. Its state follows the bar's Keyboard button too. Nothing shows it when a text field is tapped. |
| `button.wallboard_kitchen_restart` | Restarts the Wallboard's session, as the Drawer's Restart does: Kodi quits, then the browser, the Bar and the agent start again, back on the dashboard, within about half a minute. For a browser or Kodi that has stopped answering. |
| `button.wallboard_kitchen_reboot` | Reboots the machine, for maintenance. The agent is unavailable until it is back, about a minute. |
| `button.wallboard_kitchen_power_off` | Turns the machine off, for maintenance. Only the SER5's power button brings it back: there is no Wake-on-LAN. |

### A page over TV

For a page that must be seen while the Wallboard is a television, such as the
doorbell's camera page, without stopping what plays:

1. Set Browser address to the page. It covers Kodi, and the sound carries on.
   Setting it again, on a second ring, keeps it covered.
2. Set Browser address to empty. The page goes, and Kodi comes back to the
   front, still playing.

Anything else that sends the browser home while a page covers TV brings Kodi
back the same way: the bar's Home button, which shows over the page, and the
fallback. Setting Showing to TV brings Kodi back too, leaving the page behind
it; setting Showing to Browser quits Kodi.

While the page covers Kodi, Showing reads Browser and the Wallboard is not
Viewing, so the idle and absence rules wait, and the Remote's keys other than
Power do nothing.

### Sound

Wallboard Speakers are the speakers wired to the Wallboard. Room Speaker is
the kitchen's voice satellite: the Wallboard sends TV sound to Music
Assistant as the player source *Wallboard TV*, and Music Assistant plays it
there. Both play in lip sync, because Kodi's audio offset (+1200 ms, from
the Room Overlay) matches how long the Room Speaker takes, and the Wallboard
delays its own speakers by the same.

Only TV follows Sound. The browser's sound plays on the Wallboard Speakers,
undelayed, except while Kodi runs: a page over TV plays where TV does.

Two steps are made once in Music Assistant, and again if Wallboard TV is
ever removed there or the Wallboard is reinstalled:

1. **Pair it.** Music Assistant asks for a pairing code the first time
   Wallboard TV connects. The code is only in the Wallboard's log:
   `ssh -i ~/.ssh/coreelec_admin_ed25519 wallboard@wallboard-kitchen journalctl --user -u wallboard-room-speaker | grep Pairing`.
2. **Start it on the Satellite1.** In Wallboard TV's settings, set the player
   it starts playing on when a signal arrives to the Satellite1. Nothing else
   starts it.

## Reported

| Entity | Meaning |
|---|---|
| `sensor.wallboard_kitchen_since_last_touch` | Seconds since a finger last touched the screen. |

Values are published every five seconds, so a change made on the Wallboard
reaches Home Assistant within that.

## The bar

The Bar is a glass strip along the bottom of the screen, in the
dashboard's style. It is always in sight while Showing is Browser: no window,
and no page, can go full screen over it. It is never in sight while Showing
is TV, where Kodi has the whole screen.

Each button is an icon with its label, and shows a press as the finger
lands; what it does happens as the finger lifts. A highlight slides to where
the Wallboard is: Home or Browse, or neither while a page Browser address
asked for shows. Keyboard lights while the on-screen keyboard is up, however
it was shown, and TV shows it is busy until Kodi's window comes up. It is
latte or espresso as Appearance says. Changes
Home Assistant makes show on the Bar too.

| Button | Does |
|---|---|
| Home | Back to the dashboard, from anywhere, at once: closes Browse and any window opened from the last page, and forgets any page Browser address set. Over TV, it takes the page away and Kodi comes back. |
| Browse | A second browser, with an address bar, filling the screen above the bar, for typing any address. It is already running out of sight, so it shows at once. What it visits is forgotten when Home closes it, or when its own last tab closes. |
| Keyboard | Shows or hides the on-screen keyboard. |
| TV | Showing TV: Kodi, full screen. Kodi's Exit comes back to the browser. |
| More | Opens the Drawer, or closes it. It lights while the Drawer is open. |

### The Drawer

The Drawer holds the Bar's controls that are seldom needed, in a glass panel
above More. A touch anywhere outside the panel closes it, and so does every
other Bar button as it acts. It closes too whenever what is in front changes,
so it is never found open behind TV.

| Control | Does |
|---|---|
| Sound | Shows where TV sound will play, Wallboard Speakers or Room Speaker, and one touch switches it, as Home Assistant's Sound does. Above it the Drawer says the change applies from the next time TV starts: nothing is heard when it is touched, and what plays now carries on where it is. The Drawer stays open to show the change. |
| Restart | Restarts the Wallboard's session, as Home Assistant's Restart button does. The first touch only arms it: it lights and reads *Touch again*. A second touch within four seconds restarts; otherwise it disarms. |

Reboot and power off are Home Assistant's alone. Kodi's power menu still
offers only Exit.

The dashboard browser keeps one window and one tab: links and popups on a
page open in that tab, and Home and Browser address send it to its page
without restarting it, so nothing goes black.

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
  Showing to Browser. Home Assistant's idle rule, below, normally acts first;
  this covers the Wallboard when Home Assistant cannot reach it.
- **Kodi's Exit can take up to 10 seconds** to bring the dashboard back.
- **A session restart or a reboot** returns the browser to the dashboard.

## Home Assistant's rules

This repository holds the rules the Kodi Lifecycle and the Remote hold for
the other Devices, and the screen's idle rules (ADR 0028). The dashboard
repository holds the rest.

| File in this repository | Deployed to |
|---|---|
| `home-assistant/packages/wallboard_kitchen.yaml` | `/config/packages/wallboard_kitchen.yaml` |
| `home-assistant/packages/remote_kitchen.yaml` | `/config/packages/remote_kitchen.yaml` |

`wallboard_kitchen.yaml` names its inputs once, at the top:

| Input | Is |
|---|---|
| `select.wallboard_kitchen_showing` | Showing, from the agent. |
| `media_player.wallboard_kitchen` | The Wallboard's Kodi, from Home Assistant's Kodi integration. |
| `binary_sensor.satellite1_d8ba14_room_presence` | The kitchen's presence sensor. |
| `switch.wallboard_kitchen_screen` | Screen, from the agent. |
| `sensor.wallboard_kitchen_since_last_touch` | Since last touch, from the agent. |

It holds:

| Entity | Does |
|---|---|
| `binary_sensor.wallboard_kitchen_viewing` | On while Showing is TV: the Wallboard is Viewing. The dashboard repository's rules must not turn the screen off while it is on. |
| Kitchen - Wallboard leaves TV when Kodi is idle | Kodi idle and Showing TV, both for 10 minutes, sets Showing to Browser. Kodi is idle in its menus too, so 10 minutes leaves room to browse the library. |
| Kitchen - Wallboard leaves TV after a long absence | Nobody in the kitchen for 30 minutes while Showing is TV sets Showing to Browser. Kodi quits, which stops playback; Emby keeps the place to resume from. |
| Kitchen - Wallboard screen off when left alone | Turns the screen off once it has gone 15 minutes untouched, been on for 15 minutes, and been out of TV for 15 minutes, the fallback's own wait. A screen woken by presence, or a return from TV by the Remote, gets its full 15 minutes. Never while Viewing. |
| Kitchen - Wallboard screen on when someone comes in | The kitchen's presence sensor turning on turns the screen on, so the dashboard is there without a touch. Not from 10pm to 6am, Home Assistant's local time: then only a touch wakes it. |

`remote_kitchen.yaml` is the kitchen Remote's key router; see the
[Remote guide](remote.md).

### Set up

1. Add Home Assistant's Kodi integration for the Wallboard while Kodi runs:
   tap TV first, or start it out of sight with
   `ssh -i ~/.ssh/coreelec_admin_ed25519 wallboard@wallboard-kitchen systemctl --user start wallboard-kodi`.
   Settings -> Devices & services -> Add integration -> Kodi. Host
   `wallboard-kitchen`, port `8080`, no SSL; user `homeassistant` and
   `KODI_WEB_PASSWORD` from `.env`. If it asks for a websocket port, leave
   it empty: the firewall opens only the web server, so the integration
   polls over HTTP. Rename the media player to `media_player.wallboard_kitchen` if
   Home Assistant chose another ID.
2. Run `scripts/check_home_assistant.sh`.
3. Copy both packages to the paths in the table. The first time, run
   `ha core check` and restart Home Assistant Core. After that, reload
   Developer Tools -> YAML -> Template entities and Automations instead.

### Check it on the hardware

| Check | Expected |
|---|---|
| Tap TV | `binary_sensor.wallboard_kitchen_viewing` turns on, and `media_player.wallboard_kitchen` becomes idle |
| Leave Kodi with nothing playing for 10 minutes | The dashboard comes back, and Viewing turns off |
| Play something, stop it, wait 10 minutes | The dashboard comes back |
| Play something and leave the kitchen for 30 minutes | Playback stops and the dashboard comes back |
| Leave the dashboard untouched for 15 minutes | The screen turns off |
| Watch TV for more than 15 minutes without touching the screen | The screen stays on |
| Walk into the kitchen with the screen off, between 6am and 10pm | The screen turns on, and stays on for 15 minutes |
| Walk into the kitchen with the screen off, between 10pm and 6am | The screen stays off until touched |

## Availability

Every entity is unavailable while the agent is not connected: the Wallboard
is off, restarting, or cannot reach the broker. That is the whole of its
monitoring (ADR 0028), and nothing should alert on it. The dashboard
repository's rules must not turn the screen off while Viewing.
