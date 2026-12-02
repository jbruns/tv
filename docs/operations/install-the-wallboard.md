# Install the Wallboard

The kitchen's Wallboard is declared in `nixos/` and installed from the NixOS
installer over SSH ([ADR 0027](../adr/0027-the-wallboard-is-a-device-split-between-nixos-and-riar.md)).
The controller needs only `ssh` and this repository: every Nix step runs on the
Wallboard. Following this from a wiped disk brings everything back.

## Before you start

- `.env` holds `WALLBOARD_DASHBOARD_URL`.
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
4. `uv run riar apply --room kitchen`. It delivers the dashboard address
   and the Wallboard's other Named Values. The browser opens the address the
   next time it starts; `ssh root@wallboard-kitchen systemctl restart greetd`
   restarts it now.

## At the Wallboard, once

1. Sign the browser in to Home Assistant with the Wallboard's household
   account, and tick "Keep me logged in".
2. Check the screen shows the dashboard after a power cycle with no keyboard
   attached.
3. Check lockout recovery: reboot with the keyboard attached, pick the
   previous generation in the boot menu, and confirm it boots.

## Changes after the install

- `scripts/wallboard.sh apply` copies `nixos/` and rebuilds on the Wallboard.
  A rebuild that goes wrong is undone by booting the previous generation.
  A change to the session (sway or the browser launcher) takes effect when the
  session restarts: `ssh root@wallboard-kitchen systemctl restart greetd`.
- `uv run riar apply --room kitchen` converges what the Wallboard's Profile
  declares, as it does for the theater.
- `scripts/wallboard.sh lock` moves the pins to the newest commits on their
  branches. Commit the new `nixos/flake.lock`, then apply.

## Hardware notes

- The touch overlay (`aaec:c021`) disconnects every two seconds while nothing
  reads it. `hardware.nix` sets the kernel's always-poll quirk for it.
- The panel is an Acer EB321HQU C, 2560×1440, over HDMI.
- The firmware reserves part of the 16 GB for graphics, so the OS sees about
  11 GB.
