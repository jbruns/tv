# Install the Wallboard

The kitchen's Wallboard is declared in `nixos/` and installed from the NixOS
installer over SSH ([ADR 0027](../adr/0027-the-wallboard-is-a-device-split-between-nixos-and-riar.md)).
The controller needs only `ssh` and this repository: every Nix step runs on the
Wallboard. Following this from a wiped disk brings everything back.

## Before you start

- `.env` holds `WALLBOARD_DASHBOARD_URL`, and the agent's MQTT login:
  `WALLBOARD_MQTT_SERVER`, `WALLBOARD_MQTT_PORT`, `WALLBOARD_MQTT_USER` and
  `WALLBOARD_MQTT_PASSWORD`.
- `~/.ssh/coreelec_admin_ed25519` is the administrator identity.
- The router reserves the Wallboard's address for its wired MAC and resolves
  `wallboard-kitchen`.
- A USB stick with the NixOS 26.11 **minimal** ISO, x86_64.
- A USB keyboard, for the steps at the Wallboard.

## At the Wallboard

1. In the firmware setup, turn Secure Boot off and boot in UEFI mode.
2. Boot the USB stick and choose the default **Linux LTS** entry.
3. At the prompt, run `passwd` and set a temporary password. Nothing keeps it.
4. Run `ip -4 addr` and note the wired address.

## From the controller

1. `scripts/wallboard.sh install <address>`. It asks once for the temporary
   password, then **wipes the Wallboard's disk** and installs. The first time,
   it writes `nixos/flake.lock`; commit it.
2. Remove the USB stick and reboot the Wallboard:
   `ssh -i ~/.ssh/coreelec_admin_ed25519 root@<address> reboot`.
3. If this is a reinstall, remove the old host key:
   `ssh-keygen -R wallboard-kitchen`.
4. Start Kodi once, so it creates its userdata; a Run refuses a Kodi with no
   add-on database:
   `ssh -i ~/.ssh/coreelec_admin_ed25519 wallboard@wallboard-kitchen 'systemctl --user start wallboard-kodi && sleep 30 && systemctl --user stop wallboard-kodi'`.
5. `uv run riar apply --room kitchen`. It delivers the dashboard address and
   the Wallboard's other Named Values, and gives Kodi the theater's skin,
   add-ons and settings. The Run starts Kodi out of sight to compile the skin,
   and stops it again.
6. `ssh root@wallboard-kitchen systemctl restart greetd`, so the browser
   opens the address it was just given and the agent logs in to the broker.

## At the Wallboard, once

1. Sign the browser in to Home Assistant with the Wallboard's household
   account, and tick "Keep me logged in".
2. Check the screen shows the dashboard after a power cycle with no keyboard
   attached.
3. Tap TV, sign Emby for Kodi in with the household's Emby user when it asks,
   then choose Exit from Kodi's power menu.

A fresh install has one generation, so lockout recovery can be checked only
after the first change: reboot with the keyboard attached, pick the previous
generation in the boot menu, and confirm it boots.

## Changes after the install

- `scripts/wallboard.sh apply` copies `nixos/` and rebuilds on the Wallboard.
  A rebuild that goes wrong is undone by booting the previous generation.
  A rebuild that changes the session (sway or the browser launcher) restarts
  it; any other rebuild leaves it alone.
- `uv run riar apply --room kitchen` converges what the Wallboard's Profile
  declares, as it does for the theater.

## Hardware notes

- The touch overlay (`aaec:c021`) disconnects every two seconds while nothing
  reads it. `hardware.nix` sets the kernel's always-poll quirk for it.
- The panel is an Acer EB321HQU C, 2560×1440, over HDMI.
- The firmware reserves part of the 16 GB for graphics, so the OS sees about
  11 GB.
