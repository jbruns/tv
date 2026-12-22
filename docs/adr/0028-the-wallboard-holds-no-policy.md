---
status: accepted
---

# The Wallboard holds no policy

The Windows install the Wallboard replaces kept its own schedule: awake from
07:00 to 09:00, a slideshow after a timeout. Every such rule on the machine is
a rule Home Assistant cannot see or change, and Home Assistant already knows
who is in the room, what is playing and when the doorbell rings.

**The Wallboard exposes controls and reports state over MQTT, and decides
nothing about when.**

| Control | Meaning |
|---|---|
| Screen | The screen on or off. |
| Brightness | The screen's brightness. |
| Browser address | The page the browser shows. Setting it closes any free browsing. |
| Showing | Browser or TV. |
| Sound | Where TV sound plays: Room Speaker or Wallboard Speakers. Wallboard Speakers until Home Assistant sets it. |
| Keyboard | The on-screen keyboard shown or hidden. |
| Appearance | Light or Dark: the Bar, and the pages that follow the browser's colour scheme. Dark until Home Assistant sets it. |
| Restart | Restarts the Wallboard's session, as the Drawer's Restart does. |
| Reboot, Power off | The machine, for maintenance. Kodi's power menu still offers only Exit. |

It reports the screen's state, Showing, and the time since the last touch.

Two behaviours stay on the Wallboard because they must work without Home
Assistant:

- **A touch always wakes the screen.**
- **A fallback while the agent has lost its connection:** the dashboard page,
  and the screen off after 15 minutes without a touch. The dashboard's address
  is the only one the Wallboard knows. While Showing is TV the fallback waits:
  nobody touches the screen to watch, and the screen is never turned off while
  Viewing. It applies once Kodi is exited.

Home Assistant gets no SSH key on this Device. The Ugoos Devices need one for
the Kodi Lifecycle's gateway; here, entering and leaving TV is the Showing
control. The Wallboard is not monitored either: the agent's availability in
Home Assistant is enough, and the Wallboard being off is never a failure.

## The Remote

The kitchen's Remote is the same model as the theater's and works the same
way ([ADR 0025](0025-the-remote-sends-keys-to-whatever-the-display-is-showing.md)).
Power sets Showing. While Viewing, every other key goes to Kodi.

## Which repository holds which rule

Like goes with like. This repository holds what the Kodi Lifecycle and the
Remote hold for the other Devices, and the screen's idle rules; the dashboard
repository holds everything else about the dashboard and the room.

| This repository | The dashboard repository |
|---|---|
| The MQTT contract and the agent's entities | The dashboard's pages |
| Leaving TV when Kodi has sat idle for a few minutes | The screen on and off by schedule |
| Pausing and leaving TV after a long absence | The slideshow after a timeout |
| A signal that the Wallboard is Viewing | The camera page on a doorbell, then back to TV |
| The kitchen Remote's key router and Power | Timers keeping the screen awake |
| The screen off when left alone, and on when someone comes in (#235) | Appearance by time of day |

The dashboard repository's rules must not turn the screen off while Viewing.
The long-absence rule takes the room's presence sensor as an input, as the
Kodi Lifecycle blueprint takes a Display.

## Considered Options

- **Schedules and idle timers on the Wallboard.** Rejected, for the reason
  above.
- **A Bluetooth remote paired to the Wallboard, with Power bound in the
  compositor.** Rejected. It would work with Home Assistant down, but the
  theater's Remote cannot pair over Bluetooth (ADR 0025), and a second kind of
  remote is a second thing for the family to learn.
- **An SSH gateway for Home Assistant, as on the Ugoos Devices.** Rejected.
  MQTT is already there and carries every control.
