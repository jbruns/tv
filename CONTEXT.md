# Kodi Device Configuration

This context describes the desired configuration of the repository's Kodi Devices and the process of reconciling Devices with that configuration.

## Language

A term is Riar's unless a `_Realised by_` line names another engine.

**Device**:
A Kodi installation managed by this repository, and the machine it runs on.
_Avoid_: Target, host, node

**Wallboard**:
The kitchen's Device: a touchscreen on the wall that shows the family's dashboard and other pages, and is a television on request. Its Display is its own screen.
_Avoid_: Kiosk, tablet, panel

**Showing**:
Which of the two the Wallboard has in front: Browser or TV. It is a mode, not a power state, so the screen may be on or off in either.
_Avoid_: Mode, input, Kodi state

**Bar**:
The row of buttons along the bottom of the Wallboard's screen: Home, Browse, Keyboard, TV, and More, which opens the Drawer. It is always in sight while Showing is Browser and never while Showing is TV. It shows where the Wallboard is and answers every touch, and it decides nothing.
_Avoid_: Panel, dock, taskbar, navbar
_Realised by_: NixOS.

**Drawer**:
The Bar's controls that are seldom needed, kept out of sight until More is touched. A control that disrupts what is on the screen asks for a second touch before it acts.
_Avoid_: Menu, tray, settings
_Realised by_: NixOS.

**Sound**:
Where the Wallboard's TV sound plays: the Room Speaker or the Wallboard Speakers. Until it is told otherwise, the Wallboard uses the Wallboard Speakers. A change takes effect the next time Showing becomes TV, never while anything plays.
_Avoid_: Audio output, sink, output device
_Realised by_: NixOS, and Home Assistant.

**Room Speaker**:
The kitchen's voice satellite, when it plays the Wallboard's TV sound. Its own volume buttons set the level while it does.
_Avoid_: Satellite1, smart speaker
_Realised by_: Music Assistant.

**Wallboard Speakers**:
The speakers wired to the Wallboard itself.
_Avoid_: USB speakers, DAC
_Realised by_: NixOS.

**Appearance**:
Whether the Wallboard's screen is Light or Dark. Home Assistant chooses it, and the Wallboard never does; until it is told, the Wallboard is Dark.
_Avoid_: Theme, day mode, night mode

**Manageable Device**:
A Device that has completed unavoidable local bootstrap and is network-reachable over SSH.
_Avoid_: First-boot Device, prepared host

**First Contact**:
The one Run that reaches a Manageable Device using the credentials its first-boot wizard left, establishes the administrator key, and proves key-only access. A Device needs it once.
_Avoid_: Bootstrap, onboarding, enrolment

**Profile**:
A versioned declaration of desired state for a class of Devices sharing relevant platform and deployment characteristics.
_Avoid_: Baseline, manifest

**Room Overlay**:
The small set of Desired State values that tailor a Profile to the room a Device is installed in. An overlay value either overrides the Profile's value for a State Address or adds one the Profile does not declare; room values are evaluated last and win.
_Avoid_: Device profile, local override

**Desired State**:
The state a Profile declares that a Device must have.
_Avoid_: Target values, expected configuration

**Named Value**:
A Desired State value that Desired State names rather than holds, resolved from the shared `.env` file on every read. It reaches the Device and nothing else: no committed file carries it, and no Run prints it.
_Avoid_: Secret, credential, variable

**Profile Constant**:
A value a Profile states once and more than one State Address takes, so the Device cannot hold two records of one fact that disagree.
_Avoid_: Named Value, variable, default

**Resource**:
An independently observable and reconcilable unit of managed Device state.
_Avoid_: Component, task, step

**Resource Type**:
A category of Resources that share observation, planning, application, and verification semantics.
_Avoid_: Action type, handler

**State Address**:
The unique location or identity of a piece of Device state owned by one Resource.
_Avoid_: Key, path

**Settings Document**:
A Device document that holds many State Addresses, each owned independently, rather than one a Resource owns whole.
_Avoid_: Config file, settings file

**Managed State**:
Device state whose State Address is owned by a Resource in the resolved Profile.
_Avoid_: Known state

**Cleared Address**:
A State Address that exists and from which the Device resolves no value.
_Avoid_: Empty setting, null value
_Realised by_: Settings Document. Declared `unset`, applied as an empty node.

**Unmanaged State**:
Device state that no Resource in the resolved Profile owns and that reconciliation therefore preserves or ignores.
_Avoid_: Drift, absent state

**Contested Address**:
A State Address another engine rewrites on its own schedule, so no Resource can hold a value there. Contested Addresses are left as Unmanaged State. A Run may fire a Rebuild Trigger there.
_Avoid_: Volatile setting, drift, race

**Rebuild Trigger**:
A write that makes another engine regenerate an artifact it compiles, and that the engine undoes by regenerating. A Run fires one without owning the address it writes.
_Avoid_: Cache bust, force rebuild, arm

**Observation**:
The measured state of a Resource on a Device at a point in time.
_Avoid_: Current state, probe result

**Guard**:
An observed prerequisite that must hold before Riar may safely mutate a Device.
_Avoid_: Resource, warning

**Change**:
A difference between a Resource's Observation and its desired state that can be applied to the Device.
_Avoid_: Drift item, mutation

**Effect**:
A disruptive consequence required by one or more Changes, such as restarting Kodi, reloading a service, or rebooting a Device.
_Avoid_: Change, cleanup step

**Plan**:
The ordered set of Changes required to reconcile selected Resources on a Device.
_Avoid_: Effective component plan, action list

**Run**:
One attempt to observe, plan, apply, or verify selected Resources for one Device.
_Avoid_: Transaction, deployment

**Verification**:
An independent comparison of a Resource's new Observation with its Desired State after Changes have been applied.
_Avoid_: Command success, post-check

**Convergence**:
The condition in which Verification finds that a Resource's Observation matches its Desired State.
_Avoid_: Successful command, completed deployment

**Fail Forward**:
The failure semantic in which an interrupted Run stops and reports what changed, and a repeated Run is the means of reaching Convergence.
_Avoid_: Rollback, retry

**Guided Action**:
An operator-assisted operation that cannot be expressed as verifiable Desired State, such as interactive account linking.
_Avoid_: Resource, manual Resource

**Riar**:
The system that observes Resources, plans Changes, applies them, and independently verifies the resulting state.
_Avoid_: Reconciler, provisioner, desired configuration management engine

**Artifact**:
Versioned content referenced by a Profile and installed or used while reconciling a Resource.
_Avoid_: Download, payload

**Artifact Lock**:
The record of which Artifact version a Profile installs, and of the exact bytes that version is: enough for anyone, or anything, to fetch it again and know it is unchanged.
_Avoid_: Pin list, manifest, catalogue

**Artifact Patch**:
A targeted correction a Profile applies to an Artifact it does not publish, carrying its own assertion of the Artifact version it was written against.
_Avoid_: Fix, override, transform

**Release Channel**:
A publisher's list of the add-on versions it offers for one Kodi version, and where an add-on's Stable Releases are found.
_Avoid_: Index, feed, repository

**Stable Release**:
An add-on version its Release Channel offers that is not marked as a prerelease.
_Avoid_: Latest version, newest release

**Update Proposal**:
A reviewed request to move an add-on's Artifact Lock pin to a newer Stable Release, carrying a verdict on each Artifact Patch it touches. It is never accepted by the thing that raised it.
_Avoid_: Bump, upgrade PR, auto-update

**Carried Patch**:
An Artifact Patch that still applies to the proposed version unchanged.
_Avoid_: Rebased patch

**Obsolete Patch**:
An Artifact Patch whose corrected text the proposed version already contains. That is evidence upstream fixed the fault, not proof, so a reviewer confirms it before the patch is dropped.
_Avoid_: Upstreamed patch, redundant patch

**Stale Patch**:
An Artifact Patch that neither applies to the proposed version nor is already contained in it, so it must be rewritten before the Update Proposal can be accepted.
_Avoid_: Broken patch, conflicting patch

**Smart Playlist**:
A Kodi-defined saved query whose typed rules, ordering, and result limit select media for playback or navigation.
_Avoid_: Widget, static playlist

**Shortcut Node**:
An entry in a skin's menu or widget list naming what to open: a Smart Playlist, a window, or a built-in command. Shortcut Nodes nest.
_Avoid_: Widget, menu item, tile

**Display**:
The screen in a Device's room that the Device's video reaches.
_Avoid_: TV, Sony, screen

**Kodi Lifecycle**:
Starting and stopping Kodi on a running Device so that Kodi runs while its Display is on and is stopped once the Display has been off for a while. It is a runtime behaviour, not Desired State, and Riar plays no part in it. It does not apply to the Wallboard, where Kodi runs while Showing is TV.
_Avoid_: Desired Kodi state, reconciliation, power management
_Realised by_: Home Assistant.

**Keep-Running Hold**:
An operator's standing instruction that Kodi keep running on a Device whatever its Display does, until the operator lifts it.
_Avoid_: Override, keep-alive, maintenance mode

**Viewing**:
The condition in which a Device's Display is on and selected to that Device's input. A Display that is on but showing another input or its own apps is not Viewing. On the Wallboard, Viewing is Showing being TV.
_Avoid_: Display on, watching, active

**Idle Power-Off**:
Turning a Display off after its Device has been idle for the room's idle timeout while Viewing. It does not apply to the Wallboard, which leaves TV instead.
_Avoid_: Sleep timer, auto-off, standby

**Remote**:
A handheld controller that operates its room's Display, Device, audio and lighting, and the home's climate. It is not a Device.
_Avoid_: Astrion, controller, remote control
_Realised by_: Home Assistant, and the launcher on the Remote.

**Wife Acceptance Factor**:
The project's quality bar: the Device just works, the configuration stays easy to maintain, and any Device is easy to snap to its Desired State.
_Avoid_: Reliability, production readiness
