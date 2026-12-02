---
status: accepted
---

# The Wallboard is a Device, split between NixOS and Riar

The kitchen has a wall touchscreen driven by a mini PC. It shows the family's
dashboard in a browser and is a television on request, and the family expects
its Kodi to be the theater's: the same skin, add-ons, home menu, playlists and
Artifact Patches. It is neither CoreELEC nor mainly a Kodi box.

**The Wallboard is declared in this repository as the kitchen's Device, and
two engines own it:**

- **NixOS owns the machine.** One declaration states the system, the
  compositor, the browser, the bar, the Home Assistant agent, the on-screen
  keyboard, who may log in, Kodi itself, and Kodi's binary add-ons.
- **Riar owns Kodi's userdata** through a second Profile: the skin, Python
  add-ons, settings, Shortcut Nodes and Smart Playlists. Riar is not extended
  to configure the operating system, which would repeat what
  [ADR 0008](0008-restart-from-a-walking-skeleton.md) records.

It lives here because rebuilding the family's Kodi anywhere else would
duplicate most of a Profile, and this repository already owns rooms, the
Remote and the values Kodi needs.

## Where the two engines meet

- **Riar connects as the user that owns the session and Kodi**, not as
  `root`, so it writes Kodi's files as their owner. The administrator key is
  authorized for both users, and NixOS states the complete set of keys. First
  Contact and the `authorized_keys` Resource have no job on this Device.
- **A binary add-on is supplied by NixOS and enabled by Riar.** NixOS puts it
  in Kodi's own add-on directory, where Kodi finds it disabled and asks about
  it on screen. Riar writes the enabled row while Kodi is stopped, as
  [ADR 0018](0018-enable-add-ons-in-kodis-database-while-kodi-is-stopped.md)
  does for every other add-on, and installs no Artifact for it.
- **A Run leaves Kodi as it found it.** Kodi normally is not running here. A
  Run stops it if it runs, writes, starts it so the skin compiles, and stops
  it again if it was stopped before. Showing does not change, so nobody sees
  it.
- **Every Named Value reaches the Device through Riar**, including the ones
  NixOS-declared services read. There is one `.env` and one way out of it.
- **Kodi's userdata is at the theater's address.** NixOS points Kodi at
  `/storage/.kodi`, so the Wallboard's Profile is a copy of the theater's
  whose files differ only where the hardware does, and a plain `diff -r`
  shows the drift.

## Updates are pushed, and the controller needs only `ssh`

The declaration is copied to the Wallboard over SSH and built there, for the
first install and for every change after it. The Wallboard holds no
credential for any repository, and going back is the previous NixOS
generation. CI checks only that the declaration evaluates.

## Considered Options

- **Declaring it in the infrastructure repository.** Rejected. That
  repository would have to rebuild the family's Kodi by hand.
- **A plain Kodi declared in NixOS, with no Riar.** Rejected once the family's
  Kodi had to match the theater's. It was the fallback while the size of the
  Riar change was unknown.
- **An image-based Fedora, or Debian with a script.** Rejected. NixOS makes
  the whole machine one declaration that a rebuild matches. The known cost is
  that nixpkgs packages neither the NextPVR add-on nor the agent, so this
  repository carries two short package definitions.
- **Nix on the controller, with nixos-anywhere.** Rejected. The Operator has
  not used Nix, and copying the declaration and building on the Wallboard
  needs nothing installed.
- **NixOS writing the enabled row.** Rejected. Riar already writes that
  database, and one engine should.
- **One Artifact Lock shared by both Profiles.** Deferred. It halves the
  Update Proposals, and it changes how Riar loads a Profile. The identical
  addresses keep it a small step when the doubled proposals start to cost.
