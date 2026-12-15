# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- **findings/1 exporters (ADR 0003).** `findings_export.py` turns
  confirmed and likely findings into a `BB:AAAA label` symbol file
  (`sym`) or a Ghidra label script (`ghidra`, GhidraBoy block names),
  through a per-platform memory map (Game Boy first). Leads and
  superseded findings are left out; unplaceable addresses, bad lines and
  mixed ROMs are reported.
- **Grid map passages: direction and requirements as data.** An edge
  correction can now carry `from` (the cell it's crossed from),
  `requires` and `requires_back` (catalog/1 requirement lists: `[]` none,
  absent unknown), so tools can read a one-way's direction and the abilities
  a passage needs without parsing notes. `align` writes them to
  `result.json` (`passages`), and `mismatches.md` lists corrected
  one-ways with no `from` and any field mistakes, which are dropped
  rather than guessed.
- **Grid map register (`grid_map.py`, plan item A10).** Reads a map drawn on
  a grid of squares into cells, rooms and doors (edges classed by a
  per-map legend; dark-pixel runs tell door dashes from dotted grid lines,
  at any line thickness; bars that join rooms across a gap become
  bridges), then lines it up with a capture's labeled transitions:
  each labeled place gets a map room so every move crosses a fitting door.
  Maps can be wrong, so it reports the fewest disagreements it needs
  (moves with no door, places sharing a room) in `mismatches.md`, with
  rooms the capture never entered, borderline edges and bridges to
  confirm; a person settles them in a corrections file. Also writes
  `grid.json`, `result.json` and `overlay.png`.

- **Catalog format `catalog/1` and schemas.** `movie_export catalog`
  writes rooms, transitions and pickups in the format agreed across the
  repos: places keep a stable id when renamed, transitions refer to them
  by id, requirements are lists (empty for none, null for unknown), and
  evidence names the capture, frames and writer PCs. `convert-catalog`
  upgrades older `draft-1` files. JSON Schemas for findings and catalogs
  are in `schemas/`. The labeling page shows each place's id and can
  rename a place everywhere.

- **Movie videos with an overlay.** `movie_export video` encodes a pass
  recorded with a screenshot of every frame into an MP4 (ffmpeg): sharp
  scaled pixels, the movie frame number and each frame's input with a LAG
  marker in a bar under the picture, and optionally the emulator's WAV
  dump as sound, aligned to the first frame. Frame numbers match every
  other capture of the movie, so a frame seen in the video can be looked
  up directly in labels and analyses.

- **Movie research: registers, windows, flags and checkpoints.** Watched
  writes can log the CPU registers, stack words and chosen bytes at the
  moment of the write (`watch ... registers`), which shows where a copy
  routine reads from; `exec_watch` does the same when chosen code runs, on
  cores that fire execute callbacks (BizHawk 1.11.7's Gambatte does not).
  `snapshot_range` takes dense snapshots in a window and `stop_after` ends a
  pass early. `save_states` / `save_states_every` write checkpoint
  savestates, and `start_state` starts a later pass from one: verified on
  1.11.7, a pass started from a checkpoint matched the full replay in inputs,
  lag and every memory snapshot. `movie_export.py` adds `execs` (with
  `--writes` and register grouping), `writes --bits`, `flags` (first set and
  cleared frame of each bit, for item and event flags) and `shots --dark`
  (finds fades by screenshot brightness). `flags --snapshots DOMAIN` finds
  flags from periodic snapshots when their address is unknown, and `locate`
  finds where one domain's bytes sit in another (the live copy of the save
  file in work RAM).

- **Movie research for BizHawk 1.x** (`lua/legacy/movie_recorder.lua`, the
  `skills/movie-research` skill): records what a movie does, frame by frame,
  on BizHawk builds without a socket API (tested on 1.11.7, Lua 5.1). It
  writes every frame's lag flag and input, memory snapshots (periodic, listed,
  or a set delay after a watched address changes), screenshots named by why
  they were taken, and write-watches with the writing PC. A config file is
  parsed as text and never executed. Each stage and any error, with a
  traceback, go to `movie_recorder.log`, with an optional heartbeat to find
  hangs. The recorder handles 1.11.7 quirks: API functions exposed as
  userdata, `readbyterange` refusing ranges that reach a domain's end
  (self-checked against `readbyte` at setup), and a speed cap below 6400%.
  `movie_export.py` summarizes a capture, builds value timelines, and
  compares two captures (first input, lag or snapshot difference). Tested on
  Lua 5.1 (LuaJIT) and 5.4 in CI; a 284,015-frame movie recorded
  deterministically across four passes.

- **Movie research (stage 1):** `lua/legacy/movie_recorder.lua` records a
  playing BizHawk movie to files (every frame's lag flag and input, memory
  snapshots and screenshots at chosen frames, and watched memory writes with
  the writing PC). It runs in BizHawk 1.x (Lua 5.1, no sockets), so movies
  that only sync on old versions can still be studied; it refuses to run
  unless the movie plays read-only, writes only into its output folder and
  never executes its config. `skills/movie-research` reads the recordings
  (`summary`, `frames`, `writes`, and `compare`, which finds the first
  frame where two recordings of one movie diverge). CI now also runs the
  legacy Lua spec on Lua 5.1. Recorder v2 adds `snapshot_on_change` (a
  snapshot and screenshot a set delay after a watched value changes, e.g.
  on entering a room), logs each watched byte's starting value, and tags
  snapshots with their reason; `movie_export.py timeline` splits a movie
  into segments by a watched variable, such as the current room.

- **`skills/tile-graphics`**, the first skill: turns memory dumps into tile
  sheets for most tile-based systems (GB/GBC/SNES 2bpp, NES 2bpp, SNES/PCE
  4bpp, GBA 4/8bpp, Genesis 4bpp) and fully decodes Game Boy / Game Boy
  Color video (tile maps with CGB attributes, 8x8/8x16 OAM sprites, priority,
  the 10-per-line limit, DMG palettes, CGB palettes recovered from a
  screenshot) with a pixel-exact self-check. Python standard library only;
  15 unit tests. On Shantae's title screen the rebuilt screen matched
  BizHawk's screenshot 100% with 0 palette conflicts. Credits Pan Docs (CC0)
  and BizHawk's GB GPU Viewer (MIT, used as a cross-check).

- **tile-graphics round 2** (from the first evaluation's review): SKILL.md
  puts complete, verified data first (nothing trimmed; full JSON in
  `data/`), then efficiency, then a report: brief by default (answer, files,
  checks, commands), a full write-up with method when asked, and no closing
  questions. Every report stands alone: it records the `tilegfx.py` commit,
  keeps every script the agent wrote under `code/`, and may quote short JSON
  excerpts that show edge cases. A new "No dump yet?" step covers requests
  without input (live capture, or ask for just the path and format), and the
  description asks to load the skill before any dump exists, after a trigger
  test found the skill recognized but not loaded. New `gb-tiles` (VRAM banks colored by the palette each
  tile is drawn with), `montage` (side-by-side comparisons) and
  `tiles --colors/--palettes`. Every image command also writes a zoomed
  `_4x` copy. JSON is compact, with readable keys (the title-screen map went
  from 136 KB to 8 KB). `gb-verify` runs a negative control and reports
  `match`/`mismatch`/`inconclusive`; plain screenshots (fades), and palettes
  inferred under a different LCDC, now raise warnings. 21 unit tests.

- **`bizhawk_dump_memory`:** write a memory region or stored snapshot
  straight to a file (up to 16 MiB; the 4 MiB Shantae ROM takes ~90 ms), so
  external decoders can read it without the bytes passing through the agent.
  Fenced to `BIZHAWK_DUMP_DIR` from the MCP config: callers only choose a
  relative name with a .bin/.raw/.dat extension, escapes and absolute paths
  are refused, and existing files are kept unless `overwrite` is set. Each
  dump gets a `<file>.json` sidecar (domain, range, frame, SHA-256, note).

- **`bizhawk_search_bytes`:** find byte patterns with `??` wildcards
  (`CD 40 05`), exact text, or text in an unknown encoding with a relative
  search that reports the inferred mapping (e.g. `A = 0x8B`). Searches live
  memory (16 MiB cap) or a stored snapshot inside the bridge; only matches
  come back. Logic in `lua/bytesearch.lua`, tested on stock Lua 5.4. On
  Shantae's 4 MiB ROM: hex ~70 ms, text ~100 ms, relative ~0.7 s.

- **Shared hub: several MCP sessions can drive one BizHawk.** By default each
  session's server now relays to a background hub (`dist/index.js --hub`,
  started automatically on first use) that owns BizHawk's port, so switching
  between projects or reloading VS Code keeps the same BizHawk, snapshots and
  breakpoints. The hub exits after 5 minutes with no sessions and no BizHawk,
  is replaced automatically after a rebuild once BizHawk is closed, and only
  accepts local connections that open with a proper handshake. New
  `bizhawk_hub_status` tool; `BIZHAWK_HUB=0` keeps the old direct mode. See
  the README's "Several sessions, one BizHawk".

- **Unknown-value memory search:** `bizhawk_snapshot_memory`,
  `bizhawk_compare_snapshots`, `bizhawk_list_snapshots` and
  `bizhawk_delete_snapshots`. Snapshots are kept inside the bridge as compact
  strings (up to 16 MiB each, 64 MiB total) and survive `load_state`;
  comparisons (changed, unchanged, increased, decreased, changed_by,
  equal_to; u8/u16/u32/s8/s16/s32, either endianness) run there too and can
  save and narrow candidate sets, like BizHawk's RAM Search. Only counts and
  short lists go back to the agent. Logic lives in `lua/snapshot.lua` and is
  tested on stock Lua 5.4. See RECIPES 10 for controlled tests.

- **Automated tests.** `npm test` runs Node unit tests for the launcher's
  input checks, tool definitions and dispatch (including the eval off switch)
  and the TCP protocol against a fake bridge. `npm run test:lua` runs the
  sandbox escape, limit, consent-gate and json.lua checks on stock Lua 5.4;
  `npm run test:bizhawk` runs them inside real BizHawk with extra NLua-only
  checks. CI runs the Node tests on every OS/Node combination and the Lua
  checks on Ubuntu. See `docs/TESTING.md`.

- **`bizhawk_eval_lua` (opt-in):** run short Lua scripts inside BizHawk for
  logic the fixed tools can't do in one call. The server only offers it when
  `BIZHAWK_EVAL_LUA=1` is set in its config, and the bridge loads
  `lua/sandbox.lua` only on the first call. Disabled by default: the first
  call opens a confirmation dialog in BizHawk (with the system Asterisk sound
  on Windows). Its Accept button stays grayed out until the checkbox is
  ticked, and only clicking Accept enables the feature; Cancel or closing the
  window declines, after which the dialog won't reopen for 2 minutes. Once
  enabled, Disable or closing the dialog turns it off. The state is never
  saved and resets with the bridge.
  Scripts load as text only (no bytecode) into a whitelisted environment of
  memory reads, emu info, `gui` drawing, screen sizes, `gameinfo`, `bit` and
  pure math/string/table helpers. There is no `os`, `io`, `require`, `load`,
  `debug`, `coroutine`, `comm`, `forms`, `getmetatable` or NLua `luanet`, and
  every BizHawk function is wrapped so no .NET object reaches the script. An
  instruction budget and memory ceiling stop runaway code, sandbox `pcall`
  can't swallow the abort, `string.rep` is capped (including `("x"):rep`),
  and `__gc` metatables are refused. All of it lives in `lua/sandbox.lua`.

- **`bizhawk_launch` / `bizhawk_close`:** start and stop BizHawk without a
  human. Launch runs the EmuHawk set in the `BIZHAWK_EXE` env var (never a
  path from the tool call), always loads this package's `bridge.lua`, and only
  accepts an existing ROM file with a known extension. Close asks the bridge to
  call `client.exit()` after replying, and falls back to ending the process
  only if this server launched it. All process handling lives in
  `src/launcher.ts`.

- **Breakpoints:** `bizhawk_add_breakpoint`, `bizhawk_remove_breakpoint`,
  `bizhawk_list_breakpoints` and `bizhawk_get_breakpoint_hits`, on top of
  `event.on_bus_read` / `on_bus_write` / `on_bus_exec`. A breakpoint watches an
  address or a range of up to 256; each hit records the frame, address, value,
  CPU registers, the top `stack_depth` 16-bit words at SP (usually return
  addresses, i.e. the calling code), and any `capture` memory reads (e.g. a
  bank register, since the PC alone doesn't say which bank ran). Hits go to a
  per-breakpoint ring buffer (`max_hits`, default 100; `hit_count` keeps the
  true total). `pause_on_hit` pauses at the end of the hit's frame. These are
  logging breakpoints: BizHawk's Lua can't halt mid-instruction.
- **`bizhawk_get_registers`:** the CPU registers via `emu.getregisters`.
- Verified on BizHawk 2.11.1 (Gambatte, Game Boy Color): read, write and exec
  breakpoints fire; registers include `ROMX BANK` / `WRAM BANK`.

### Changed

- Dependabot updates are no longer auto-merged; each one is reviewed and
  applied by hand.
- Examples in tool descriptions, docs and tests use made-up names instead of
  a real game's.
- **`movie_export catalog`: a "glitch" label is a visit, not a door.** The
  player really arrived (a clip through a wall, a corrupted warp), so the
  place and its visit stay and the next move starts from it, but no
  transition is written: a glitch is not a door a randomizer may use.
  Glitch labels used to become transitions of kind "glitch".

- **findings/1 evidence has a static shape** (dashboard ADR 0003, decision of
  2026-10-26). An evidence entry is exactly one of a capture entry
  (`capture`, `frames`, `method`, optional `writers`/`note`) or a static entry
  for facts read from the ROM (`source: "rom"`, `method` starting
  `static: `, optional `rom_sha1`, `at` as `BB:AAAA`, `note`). Both reject
  unknown keys, so mixed entries and typos fail. The format string stays
  `findings/1`; existing catalogs still validate. New
  `skills/movie-research/tests/test_schemas.py`, run in CI with a pinned
  `jsonschema`. The catalog/1 requirement fields gained descriptions.
- **Game data lives in the asset store.** The tile-graphics evals read their
  inputs from `$CLAUDEWORK_ASSETS/dumps/tile-graphics-inputs/` (`grade.py`
  falls back to `<workspace>/inputs` when the variable is unset). Movie
  captures moved from `E:/ClaudeWork/movies` to
  `$CLAUDEWORK_ASSETS/movies`, and the bundled BizHawk reads firmware from
  `$CLAUDEWORK_ASSETS/firmware`. `bizhawk-claude/` itself has not moved.

### Fixed

- **`bizhawk_load_state` no longer reports success when nothing loaded.**
  BizHawk answers `false` for a missing file or a state it rejects and keeps
  running where it was; the bridge ignored that, so a caller could read stale
  RAM as the requested state. It's now an error that says why, and a good
  load reports the framecount before and after. `bizhawk_save_state` checks
  its result the same way (`lua/statefile.lua`).
- **A pause_on_hit breakpoint no longer wedges the bridge.** The breakpoint
  callback paused emulation mid-frame, so the next `emu.frameadvance()` in
  `frame_advance` or `play_input_sequence` waited forever and every later call
  timed out until BizHawk was killed. The callback now only requests the
  pause; the frame loops stop at the end of that frame and pause there, as the
  tool description always said. `frame_advance` reports
  `Advanced K of N frame(s): breakpoint #ID paused emulation`, and
  `play_input_sequence` stops with `stop_reason: "breakpoint #ID"`.
- **Hub restart loop after a rebuild:** a session started before
  `npm run build` treated the newer hub as stale, shut it down, respawned the
  same newer build, and did it again on every call, cutting off a BizHawk
  that was still connecting. Sessions now compare build stamps and replace
  only an *older* hub; an older session keeps using the newer hub and says
  to restart the session (`compareBuilds`, regression test included).

- **Tool arguments are now validated against each tool's schema** (using the
  MCP SDK's Ajv validator; no new dependency). Malformed arguments, such as a
  frame written `{"Start": true}` without its `buttons` wrapper, used to reach
  the bridge and silently do nothing; they now fail with a clear message.
- **A second Claude session no longer gets a dead bizhawk server.** When the
  port is taken (another session's mcp-bizhawk), the server stays up, every
  tool explains the situation immediately, `bizhawk_launch` refuses (a
  BizHawk started then would connect to the other session), and the listener
  retries every 5 s, taking over when the port frees up.
- **Calls fail fast when no BizHawk is connected** (after a 2 s grace period)
  with setup advice, instead of waiting out the 10 s timeout.
- The server now reports its real version (from `package.json`) instead of
  `0.1.0`, and its startup message no longer points at a BizHawk menu that
  doesn't exist.
- **Input never reached single-controller cores (Game Boy / GBC).**
  `joypad.set(buttons, player)` prefixes names with `P<n> `, but those cores
  name buttons without one, so `press_buttons`, `press_buttons_multi` and
  `play_input_sequence` silently pressed nothing. The bridge now detects the
  naming and refuses `player` > 1 on single-controller cores.

- **The bridge crashed when BizHawk was opened without the socket flags**
  (e.g. from the Windows GUI): `socketServerIsConnected` threw a .NET
  NullReferenceException. BizHawk 2.11 only creates its socket client from
  `--socket_ip` / `--socket_port`, and Lua can't create one later, so the
  bridge now detects this at startup and prints how to fix it (shortcut,
  command line or `bizhawk_launch`). The README no longer suggests a menu
  setting for it.

- The server kept treating the bridge as ready after BizHawk disconnected.

- **The bridge stopped answering while BizHawk was paused.** Its main loop
  called `emu.frameadvance()`, which doesn't return while emulation is paused,
  so every tool call timed out until someone unpaused by hand (including
  `bizhawk_unpause` itself). While paused, the loop now calls `emu.yield()`,
  which keeps the script polling without advancing a frame.
- **`bizhawk_pause` / `bizhawk_unpause` failed on BizHawk 2.x** with
  "emu.pause not available": 2.x pauses through `client.pause` /
  `client.unpause`. The bridge now uses `emu.pause` where a build has it and
  falls back to `client.pause`, and `capabilities.pause`/`unpause` report either.
- **`bizhawk_frame_advance` and `bizhawk_play_input_sequence` from a paused
  state** step exactly the requested frames and leave emulation paused
  (they unpause for the steps and pause again).
- Verified on BizHawk 2.11.1 (Gambatte, Game Boy Color).

## [0.2.0] - 2026-07-19

### Added

- **`bizhawk_press_buttons_multi`** — set several controllers' input on the
  SAME upcoming frame in one call (array of `{player, buttons}`). The bridge
  does one `emu.frameadvance()` per tick, so two separate `bizhawk_press_buttons`
  calls land on *different* frames; this applies them all before the next single
  advance, enabling true simultaneous multi-controller input (P1 + P2 acting on
  the same frame) for 2-player fighting/racing/co-op titles. One-frame input,
  same as `bizhawk_press_buttons`. Adds a shared `set_joypad` bridge helper.
  Closes the multi-controller half of the completeness gap from the Glama
  profile. (Per-controller *addressing* — driving P2/P3/P4 individually — was
  already supported via the `player` parameter on `bizhawk_press_buttons` and
  `bizhawk_play_input_sequence`.)
- **`bizhawk_search_memory`** — Cheat-Engine-style value scan with iterative
  narrowing. FIRST scan (no `addresses`) sweeps a domain — or a
  `start`/`length` window — for cells equal to `value` at width `u8`/`u16`/`u32`
  and returns the matching per-domain offsets; NEXT scan (pass the prior
  `addresses`) re-reads only those and keeps the ones that still match, the
  classic "the value changed — which candidates hold now?" loop. Uses a
  bulk-read fast path (`memory.read_bytes_as_array` / `readbyterange`) when the
  build exposes one, falling back to a `read_u8` loop, and caps scan size and
  result count to keep the single-frame stall bounded. Closes the memory-search
  half of the completeness gap flagged on the Glama profile.

## [0.1.6] - 2026-06-11

### Changed

- **BREAKING: minimum Node version raised from >=18 to >=22.** Node 18 (EOL
  April 2025) and 20 (EOL April 2026) are no longer supported; only active
  LTS lines are. CI matrix now tests Node 22 + 24, and workflow actions
  bumped to `actions/checkout@v5` / `actions/setup-node@v5` (the v4 actions'
  Node 20 runtime is deprecated by GitHub as of June 2026).
- **Docker base image moved to Debian 13 (trixie).**
- **README badges added** for Socket, Snyk, Bundlephobia, and npmgraph.

### Security

- Bumped transitive dependencies to resolve outstanding `npm audit`
  advisories.

## [0.1.5] - 2026-05-15

Tier 3 of agent-vision: labeled memory observations alongside screenshots,
and stop-on-memory-change for goal-driven play that terminates early
instead of running fixed-length batches past the goal.

### Added

- **`observe_memory` parameter on `bizhawk_play_input_sequence`** —
  array of `{name, domain, address, width}` reads to perform at each
  observation point (alongside any screenshot from `screenshot_every`).
  Each observation in the result includes a `memory: {name: value, ...}`
  field with the labeled readings. Width is `"u8"` | `"u16"` | `"u32"`.
  Lets the agent see screenshot + Samus's HP + X/Y + room ID all in one
  observation block instead of having to make follow-up reads.
- **`stop_on_memory_change` parameter on `bizhawk_play_input_sequence`** —
  `{domain, address, width}`. The bridge reads the value before the
  first frame, re-reads after every frame, and aborts the sequence the
  moment it changes. Result includes `stopped_early: true` and
  `stop_reason: 'memory_changed'`. A final observation is always
  captured at the stop frame regardless of the normal cadence. Killer
  use case: watch the room ID — Samus walks through a door, room ID
  changes, play stops at the exact transition frame.

### Why this matters

With Tier 2 (v0.1.4) the agent could SEE Samus's trajectory inline.
With Tier 3 the agent can ALSO see numerical state at each
observation point (HP, position, room ID, etc.) AND have the bridge
auto-terminate when a goal is reached, instead of overshooting by 100
frames because the play batch was sized too long. The pattern:

```
play 200 frames with:
  screenshot_every: 60
  observe_memory: [{name:"x",domain:"WRAM",address:0xAF6,width:"u16"},
                   {name:"room",domain:"WRAM",address:0x79B,width:"u16"}]
  stop_on_memory_change: {domain:"WRAM",address:0x79B,width:"u16"}
→ stopped at frame 134, screenshots show approach to door,
  per-obs x position confirms forward progress, final obs shows
  new room ID
```

That's a complete "walk forward until I reach the next room"
abstraction in one tool call.

[0.1.5]: https://github.com/dmang-dev/mcp-bizhawk/releases/tag/v0.1.5

## [0.1.4] - 2026-05-15

Agent-vision pass — inline screenshots during input playback, so agents
driving the bridge can SEE the trajectory of an input batch in the
same tool call that runs it.

### Added

- **`screenshot_every` parameter on `bizhawk_play_input_sequence`** —
  if set, the bridge captures a PNG every N frames during playback
  (plus one extra at the final frame). The Node side reads each PNG
  back from disk, base64-encodes, and returns the screenshots as
  inline `image` content blocks in the MCP tool response. The agent
  sees Samus's whole trajectory in one round-trip — no separate
  screenshot/read calls, no temp-file management.
- **`screenshot_dir` and `screenshot_prefix` parameters** — control
  where screenshots land on disk and what they're named. Defaults:
  `C:/temp` and `obs`. Files are named `<prefix>-NNNN.png` where NNNN
  is the zero-padded frame offset within the batch.

### Why this matters for agent-driven play

Without inline observation, an agent playing the game has to:
1. Send an input batch
2. Wait for it to finish
3. Call screenshot to a path
4. Read the PNG back to view it
5. Decide next move
6. Send next batch

Each "look" between batches is multiple tool calls AND lets the bridge
idle-tick the game forward during the agent's thinking time (which we
empirically measured at ~1800 frames lost per 30 seconds of agent
think-time during the Super Metroid play session in v0.1.3). With
`screenshot_every` baked into the play call itself, observation
happens DURING the play (at exact frame offsets), and the agent sees
multiple snapshots inline in the same response. No drift, full
observability, one round-trip.

### Empirical validation

Tested against Super Metroid Ceres opening: a 200-frame batched play
with `screenshot_every: 60` returned 4 PNGs inline showing Samus's
exact trajectory (walking right, falling mid-air, landing, walking
right again). All visible in one tool response without any follow-up
read calls.

## [0.1.3] - 2026-05-15

Batched input-playback RPC delivers a 5× wall-clock speedup for multi-frame
input sequences — enabling near-native-speed `.bk2` movie replay through the
bridge instead of a 12-fps stuttery crawl.

### Added

- **`bizhawk_play_input_sequence`** — new MCP tool that takes a `frames`
  array (each element is `{buttons, player}`) and runs `joypad.set +
  emu.frameadvance` per element ENTIRELY SERVER-SIDE in a single bridge
  round-trip. Empirically validated against a 1242-frame Super Metroid
  `.bk2` movie: per-frame mode (looping `press_buttons` +
  `frame_advance(1)` from the client) took 103.3 seconds at 12 fps
  wall-clock; batched mode (one RPC per 200 frames) took **20.9 seconds
  at 59.4 fps** — within 1% of native 60fps emulation speed.
- **`play_input_sequence` Lua handler** in `bridge.lua` — the batch
  driver. Iterates `frames`, calls `joypad.set` then `emu.frameadvance`
  per element, returns `{played, final_framecount}`. Blocks the bridge's
  outer poll loop for the duration of the call (no interleaving with
  other RPCs, no heartbeat), so callers should chunk long sequences
  into batches of ≤200 frames to keep the bridge responsive.
- **`scripts/replay-bk2.cjs` now uses batched mode by default** — chunks
  the parsed input log into 200-frame batches and ships each via
  `play_input_sequence`. The per-batch progress log now reports
  `final_framecount` for verification.

[Unreleased]: https://github.com/dmang-dev/mcp-bizhawk/compare/v0.2.0...HEAD
[0.2.0]: https://github.com/dmang-dev/mcp-bizhawk/releases/tag/v0.2.0
[0.1.6]: https://github.com/dmang-dev/mcp-bizhawk/releases/tag/v0.1.6
[0.1.4]: https://github.com/dmang-dev/mcp-bizhawk/releases/tag/v0.1.4
[0.1.3]: https://github.com/dmang-dev/mcp-bizhawk/releases/tag/v0.1.3

## [0.1.2] - 2026-05-15

Bug fixes discovered during a live Super Metroid RAM-hunt session.

### Fixed

- **Orphan process on MCP client restart.** When the MCP client (Claude
  Code, Claude Desktop, etc.) exited, our stdio handshake closed but
  the TCP listener for `bridge.lua` kept the event loop alive — leaving
  an orphaned `node` process bound to port 8766. Every subsequent
  client restart then failed with `EADDRINUSE` until the orphan was
  manually killed. Added shutdown handlers in `src/index.ts` that
  listen for stdin close, `SIGINT`, and `SIGTERM` and call `bh.stop()`
  to release the port.
- **`bizhawk_press_buttons` description was misdocumented.** Previous
  text claimed `press_buttons + frame_advance(count=N)` would hold the
  button for all N frames. Empirically false: BizHawk's `joypad.set`
  is single-frame, so frames 2-N of the advance see no input.
  Confirmed on Super Metroid — a 60-frame advance after one
  `press_buttons(Right)` moved Samus the same +1 pixel as a 10-frame
  advance, proving frames 2-60 had no input held. Rewrote USAGE to
  mandate INTERLEAVED `press_buttons + frame_advance(1)` for
  multi-frame holds.

### Added

- **`docs/SUPER-METROID-ADDRESSES.md`** — WRAM address map for Super
  Metroid (Japan, USA), discovered live via `mcp-bizhawk`. Covers the
  Samus stats block (HP at `0x09C2` verified, missiles/supers/PBs/
  reserves at canonical offsets) and Samus position
  (`0x0AF6`-`0x0AFC`). Includes snapshot-diff hunt recipe and
  snap-rollback experimentation pattern.

## [0.1.1] - 2026-05-15

Tool description quality pass — written to Glama's Tool Definition Quality
Score (TDQS) rubric so every tool maximizes Purpose Clarity, Usage
Guidelines, Behavioral Transparency, Parameter Semantics, Conciseness,
and Contextual Completeness.

### Added

- **`current_memory_domain`** field in `bizhawk_get_info` output — reports
  which domain memory r/w tools default to when `domain` is omitted.
  BizHawk's "current" domain can drift after savestate loads or other
  Lua scripts changing it, so surfacing it explicitly avoids silent
  reads from the wrong address space.

### Changed

- **Every tool description rewritten to the PURPOSE / USAGE / BEHAVIOR /
  RETURNS template** — explicit error conditions ("Returns an error if
  domain is unknown / address out of range / value exceeds max"),
  explicit when-to-use-this-vs-sibling guidance ("for spans use
  bizhawk_read_range — one round-trip vs N frame-latency hops"),
  explicit destructive-behavior notes for every state-mutating tool
  ("DESTRUCTIVE: overwrites with no undo; snapshot via
  bizhawk_save_state first"), and explicit return-value shape.
- **Every parameter now has a `description`** that adds context beyond
  the JSON Schema (alignment requirements, address-space conventions,
  range justifications, units). Domain-parameter and address-parameter
  descriptions are factored into shared constants for consistency.
- **`additionalProperties: false`** added to all tool schemas to fail
  fast on misspelled parameter names.

## [0.1.0] - 2026-05-15

Initial public release.

### Added

- **Lua bridge (`lua/bridge.lua`)** that runs inside BizHawk's Lua Console,
  polling an external TCP server once per frame to ferry commands and replies.
  Runs on BizHawk 2.6.2+.
- **Pure-Lua JSON encode/decode (`lua/json.lua`)** with no external deps.
- **Node.js MCP server (`dist/index.js`)** that hosts the TCP listener
  BizHawk dials into. Inverted transport pattern compared to mGBA-style
  bridges: BizHawk's Lua doesn't have native server sockets, only an
  outbound `comm.socketServer*` client.
- **18 MCP tools**: `bizhawk_ping`, `bizhawk_get_info`,
  `bizhawk_list_memory_domains`, `bizhawk_read8/16/32`,
  `bizhawk_write8/16/32`, `bizhawk_read_range`, `bizhawk_write_range`,
  `bizhawk_press_buttons`, `bizhawk_pause`, `bizhawk_unpause`,
  `bizhawk_frame_advance`, `bizhawk_reset`, `bizhawk_screenshot`,
  `bizhawk_save_state`, `bizhawk_load_state`.
- **Multi-system support**: NES, SNES, GB/GBC/GBA, Sega
  Master System / Genesis / 32X / Saturn, N64, PSX, Atari
  2600/5200/7800, Lynx, ColecoVision, Intellivision, and more — every
  system BizHawk's cores cover. Memory r/w accepts an optional `domain`
  parameter so per-platform memory maps (`WRAM`, `VRAM`, `CARTROM`,
  `68K RAM`, `RDRAM`, `MainRAM`, etc.) are addressable directly.
- **Capabilities map** in `bizhawk_get_info` reports which optional
  emu/client/savestate/joypad/memory methods this BizHawk build exposes,
  so tools can return clean errors instead of `attempt to call a nil value`.
- **Cross-platform install paths**: `npm install -g mcp-bizhawk`,
  `npx -y mcp-bizhawk`, or clone-and-build.
- **GitHub Actions CI** building on Node 18/20/22 across
  Linux/macOS/Windows.
- **Dockerfile + glama.json** for the [Glama MCP registry](https://glama.ai/mcp/servers).

### Worked around (BizHawk Lua API quirks)

- BizHawk's socket server (since 2.6.2) requires **incoming** messages
  to be length-prefixed as `"{length:D} {message}"` — same framing it
  uses for outgoing. Without the prefix, BizHawk's parser silently
  drops the line and `socketServerResponse()` returns empty. The Node
  side now wraps every payload via a `sendFramed()` helper. Documented
  in `Lua/_docs_luacats/comm.d.lua` line 126; missed by us at first
  because our outgoing parser already strips the prefix.
- `comm.socketServerSend(s)` returns a NUMBER (status / bytes sent),
  NOT the server reply. To receive, you must call
  `comm.socketServerResponse()` separately. The bridge does receive
  first (carrying back the previous frame's reply) then send for the
  current frame, decoupling round-trip across a frame boundary.
- BizHawk exposes .NET methods as **userdata** with `__call`
  metamethods, not as plain Lua functions — so capability detection
  has to accept both (`type(v) == "function" or type(v) == "userdata"`).
- `memory.getmemorydomainlist()` returns a 0-indexed Lua table; the
  bridge re-packs into a contiguous 1-indexed array so the JSON
  encoder serializes it as a clean array rather than an object with
  string keys.

[0.1.2]: https://github.com/dmang-dev/mcp-bizhawk/releases/tag/v0.1.2
[0.1.1]: https://github.com/dmang-dev/mcp-bizhawk/releases/tag/v0.1.1
[0.1.0]: https://github.com/dmang-dev/mcp-bizhawk/releases/tag/v0.1.0
