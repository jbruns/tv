# TV sound through the Satellite1 (spike #196)

The spike asked whether the Wallboard's TV sound could play through the
kitchen's Satellite1 with a fixed delay set in Kodi. It ran by hand on
2026-12-17, with Music Assistant 2.11.0 and Satellite1 firmware v0.2.2.

**Result: adopt.** The Wallboard Speakers stay, and are the default (#186).

## What was measured

| | |
|---|---|
| Lip sync | Held for an hour of a live channel, judged by eye |
| Kodi audio offset | +1200 ms ("Ahead by", which delays the video) |
| Restarts | Still in sync after changing channel, leaving TV and coming back, restarting the source, and rebooting the Satellite1 |
| Dropouts | None |
| Levels for TV | Kodi at 100%, Satellite1 at 60% |
| Loudness | The maximum is a little low for a small speaker, but 60% is enough |

## The path

1. Kodi plays to PipeWire's default output.
2. That output is a null sink, `sendspin`, whose monitor is the default input.
3. `sendspin source` captures that input and sends it to Music Assistant as
   FLAC at 48 kHz. The Satellite1 accepts FLAC and PCM, not Opus.
4. Music Assistant plays the input on the Satellite1. Its "start playing when
   a signal arrives" setting starts it with no other rule.

Music Assistant keeps ownership of the speaker, so music and TV are two of its
sources. `sendspin serve` cannot do this: a player follows one server at a
time, and an unpaired server cannot take playback from a paired one.

## What it took, and what a service must carry

- **`source` is unreleased.** It exists only on sendspin-cli's `main`.
  sendspin 9.1.0, the newest release and nixpkgs' version, falls back to the
  player when given `source`.
- **`main` needs aiosendspin 12.0.0** and aiosendspin-mpris 3.0.0. nixpkgs has
  aiosendspin 10.2.2, which fails with `source_support is required when SOURCE
  role is specified`. aiosendspin 12 adds `cpace` and `noiseprotocol`, both in
  nixpkgs.
- **nixpkgs' version-patch hook** stops the build when the version matches
  `pyproject.toml`, and it has no opt-out. Replacing
  `pyprojectVersionPatchPhase` in `prePatch` gets past it.
- **Connect out, do not listen.** Music Assistant never connected to the
  source's mDNS listener (port 8929). `--url ws://<music-assistant>:8927/sendspin`
  works, and needs no firewall opening on the Wallboard.
- **Pairing.** The first connection asks for a code in Music Assistant. The
  source prints it only to its log (`Pairing required: enter pairing code …`).
  The pairing is kept in the user's `~/.config/sendspin`.
- **Signal threshold.** The source treats input below −50 dB as silence. Quiet
  passages caused no stops in the hour.

The exact build used is on #196.

## Facts that shape the slices

- **The delay is fixed when each stream starts.** Sendspin's delay grows if
  the sender stalls and never shrinks again. Music Assistant's input path aims
  at 500 ms and corrects drift. In practice it measured about 1.2 s end to end,
  and stayed the same across every restart tried.
- **Kodi has one audio offset, not one per output.** Its default is
  `<defaultvideosettings><audiodelay>` in `guisettings.xml`, clamped to ±10 s.
  `advancedsettings.xml`'s `<video><latency><delay>` reaches only ±600 ms.
- **"Set as default for all media" did not persist on Kodi 21.** After the
  spike, `guisettings.xml` still held `<audiodelay>0.000000</audiodelay>`.
  The 1.2 s offset was saved only as a per-video setting, one row in
  `MyVideos131.db`'s `settings` table for the channel watched
  (`pvr.nextpvr` stream). The restart checks passed anyway, so for that
  session Kodi used the offset even after the channel changed. It is
  unproven whether Kodi applies a default that Riar writes into
  `guisettings.xml`.
- **TV is mastered about 10 dB quieter than streamed music** (about −24 LUFS
  against −14). The Satellite1 needs a higher level for TV than for music or
  voice replies.
