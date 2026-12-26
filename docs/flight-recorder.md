# FlightRecorder

The Swift side of the flight recorder: enough to name a binary from a crash
or resource report, measure a process, and keep a bounded local record of
runs. It runs on macOS 14 and later, imports only Foundation, Darwin and
`os`, and writes only where the caller points a `ReceiptLog`. Nothing is
uploaded.

## Symbols

Each comb and polytop release publishes `symbols.json`: one record per binary
and target, `{binary, target, uuid_or_build_id, asset}`, where `asset` is the
release asset holding its `.dSYM.zip` (macOS) or `.debug.zst` (Linux).
`SymbolManifest(json:)` reads it and refuses a manifest that breaks the
release jobs' contract: an empty identity, an identity listed twice, or an
asset that isn't a bare file name. `record(for:)` finds an identity however a
report writes it: any case, with or without hyphens or angle brackets.

`BinaryImage.loaded()` lists each loaded Mach-O image with its `LC_UUID`
(uppercase and hyphenated, as `dwarfdump --uuid` and the manifest write it)
and its load address. With the manifest, that is what
`atos -o <dSYM>/Contents/Resources/DWARF/<binary> -l <load address>` needs.

## Process usage

`ProcessUsage.read(pid:)` uses `proc_pid_rusage(RUSAGE_INFO_V2)`, which needs
no privileges for a process of the same user. It returns nil for a process
that has exited or belongs to someone else, and on iOS, which has no reader.

- **CPU time** is converted from Mach absolute-time ticks. On Apple silicon a
  tick is 125/3 ns, so treating the raw value as nanoseconds reads about 42
  times too low.
- **Footprint** is the current physical footprint in KiB. macOS keeps no peak
  here; comb's receipt calls the same number `max_rss_kb`.
- **Disk bytes** are physical reads and writes after the cache, for this
  process only, not its children.

## Receipts

`RunReceipt` is the line comb's CLI appends to `~/.comb/state/runs.jsonl`
(comb `crates/comb/src/telemetry.rs`): `ts`, `pid`, `ppid`, `version`,
`commit` (12 hex characters or `unknown`), `subcmd`, `caller` (`timer`,
`app`, `hook` or `cli`; anything else becomes `cli`), `wall_ms`, `user_ms`,
`sys_ms`, `lock_wait_ms`, `max_rss_kb`, `bytes_written`, `bytes_read`,
`exit_code`. It decodes comb's lines unchanged. A receipt written where usage
can't be read leaves the usage fields out instead of writing zeros.

`RunStart` marks when a run began; `receipt(...)` measures it so far.
`ReceiptLog` appends one JSON line per call with comb's rules: one
`O_APPEND` write under the directory's `runs.lock` (the same `flock` comb's
CLI takes, so both can share a directory), files created 0600, and at most
two files: when the next line would pass the limit (2 MiB by default) the
file becomes `<name>.1`, replacing the previous one. It fails open: an
unwritable directory, a lock busy for 100 ms or a short write drops the line
and returns false.

`Counter` is a named count cheap enough to bump from a view's `body` in a
release build.

## Surface usage

`SurfaceUsage` is an immutable schema-1 receipt with epoch-second `ts`, `app`,
`version`, `surface` and `action`. App product IDs are exactly `comb`, `polytop`
and `desk`. Surfaces are `prompts`, `today`, `fleet`, `runs`, `context`,
`library`, `knowledge`, `memory`, `skills`, `usage`, `dream`, `settings`,
`instructions`, `since`, `upkeep`, `decided`, `host`, `resources`, `machines`,
`agents`, `messages`, `effects`; actions are `view`,
`open`, `create`, `edit`, `copy`, `resolve`, `export`, `toggle`.
Enums and the failable string adapter refuse unknown values. Versions must
have 1–4 dot-separated numeric components of 1–8 ASCII digits each; no titles,
prompts, hostnames, paths or queries belong in any field.

`SurfaceUsageLog(directory:enabled:)` writes `surface-usage.jsonl` through
`ReceiptLog`: 0600 files, 2 MiB rotation to `.1`, the same bounded lock wait,
and no upload. Call `record` from any actor; a serial utility queue performs
all encoding and filesystem I/O. At most 128 events are pending; overload,
lock contention and filesystem errors drop receipts. A true return means
queued, not persisted. This is sampled best-effort evidence, not an exact
count of every interaction.

Logging defaults to enabled. Pass `enabled: false` (for example from an app's
persisted preference), or change `log.enabled` at runtime. Disabled logging
queues nothing and drops queued events not yet started; an in-flight write
may finish. Existing receipts are not deleted. Apps choose their own local
storage directory and map navigation/actions explicitly onto the enums;
this package does not instrument views automatically.

### App vocabulary mapping

- Desk Day-1: Fleet → `fleet`, Runs → `runs`, Context → `context`,
  Library → `library`.
- Comb: Needs You (including the Today alias) → `today`; Instructions →
  `instructions`, Since → `since`, Upkeep → `upkeep`, Decided → `decided`,
  Host → `host`. Other named sections use the matching slug (for example
  Knowledge → `knowledge`, Prompts → `prompts`, Dream → `dream`).
- Polytop: Resources → `resources`, Machines → `machines`, Agents → `agents`;
  Usage → `usage`, Messages → `messages`, Effects → `effects`. Keep these
  distinct rather than folding them into `fleet` or `runs`: the receipts
  should distinguish which screen was used, not just its broader category.

These are mappings for adopting apps, not automatic instrumentation or
app-specific types in this package. New vocabulary requires a package release;
unknown strings continue to fail closed.

## Not here yet

The flight recorder's next slice (`neon-round2.md`, slice 2) adds the mapped
`.flight` file, heartbeat and main-thread CPU, the 10-second memory ring,
the scrubbed UI state and the detached `flight-watch` child that captures
`sample` and `footprint` on a hang. It builds on these types.
