# Agent UI catalog

An agent that needs a person to decide something sends the decision as data:
a JSON document naming components from this catalog. The app draws it with
PolliDesign's own parts, so an ask arrives as the state it is about, the
inputs its answer needs and up to three actions, never as a fixed
two-button box with a free-text escape hatch. Nothing the agent sends runs.

`AgentSurface` reads a document, `AgentSurfaceView` draws it, and a press
comes back to the app as an `AgentAction`. The four documents in
[agent-ui/](agent-ui/) are real Polli decisions and the worked examples for
everything below.

## Where it comes from

- **[A2UI](https://a2ui.org) v0.9.1**, Google's open protocol for
  agent-generated UI, current as of December 2026 (1.0 is a release
  candidate). The grammar here is A2UI's: a flat list of components that
  name their children by id, a data model that inputs bind to with
  `{"path": "/pointer"}`, and an `action.event` that a press sends back
  with its context resolved. The catalog is Polli's; A2UI expects each
  client to bring its own.
- **[json-render](https://json-render.dev)** (Vercel Labs): the catalog is
  the contract, and the model may only emit what it declares.
- **MCP Apps** put UI in a chat as HTML in a sandboxed iframe. That is the
  route this catalog refuses: nothing here is markup or script.
- **Executor** (Rhys Sullivan, `executor.sh`) asks a person before a
  destructive tool call runs, and its `apps` framework passes MCP Apps
  through from upstream servers. In November 2026 he wrote that he had
  replaced the framework syntax he first invented with Effect and plain MCP
  and APIs: "I want to own less". This catalog takes the same lesson: adopt
  A2UI's grammar, own only the parts.

## The document

```json
{
  "schema": 1,
  "surfaceId": "pl-1395-gpu-browser-checks",
  "catalogId": "https://github.com/polli-labs/polli-design/blob/main/docs/agent-ui-catalog.md",
  "components": [
    {"id": "root", "component": "Decision", "ask": "Where should GPU browser checks run?",
     "exhibit": ["worm-3090"], "children": ["route", "answer"], "origin": "GPU browser-checks lane"},
    {"id": "worm-3090", "component": "LiveProbe", "subject": "worm · RTX 3090",
     "check": "Chromium WebGL shader and readback", "state": "ok"},
    {"id": "route", "component": "ChoiceGroup", "value": {"path": "/route"},
     "options": [{"value": "worm", "label": "On worm"},
                 {"value": "blade", "label": "On blade, once a card is free"}]},
    {"id": "answer", "component": "ActionBar", "actions": [
      {"label": "Set the route", "requires": "/route",
       "action": {"event": {"name": "route_gpu_browser_checks",
                            "context": {"host": {"path": "/route"}}}}}]}
  ],
  "data": {}
}
```

| Field | Is |
|---|---|
| `schema` | `1`. A reader refuses any other |
| `surfaceId` | The asker's id for this decision; a press sends it back |
| `catalogId` | The URL above, exactly |
| `components` | 1 to 32 components; one has id `root` and is the `Decision` |
| `data` | An object: what the inputs start with and write to. Optional |

A schema-1 document is the payloads of three A2UI v0.9 messages in one
object: `createSurface` (`surfaceId`, `catalogId`), `updateComponents`
(`surfaceId`, `components`) and `updateDataModel` (`surfaceId`, path `/`,
`data`). An app can store, diff and replay it as one file. The components
keep A2UI's shape (`id`, `component`, child ids, path bindings,
`action.event`), so an A2UI client that implements this catalog could take
them unchanged; that hasn't been run against A2UI's own validator yet.

## Components

| Component | Draws | Properties |
|---|---|---|
| `Decision` | The plate: box-free exhibit, serif ask, hairlined inputs, action bar, quiet footer with live age (`Age`) and proof | `ask`; `exhibit` and `children`, ids; `origin`; `voice` (`theirs` or `yours`, default `theirs`); `raised`, ISO 8601; `proof` |
| `LiveProbe` | One check of one thing: a solid square when it passed, a hollow square when it failed, the row dimmed when it couldn't run; the reading, quiet live age (`Age`) when `observed` is set, and a continuous receipt | `subject`; `check`; `state` (`ok`, `failed`, `unavailable`); `reading`; `metric` (`label`, `before`, `after`, `unit`: `bytes`, `seconds`, `count` or `percent`); `observed`; `proof` |
| `MoveDiff` | Text leaving one place for another: struck where it was, washed where it lands, in a `BeforeAfterFrame` | `from`; `to`; `lines`; `becomes`, when what lands differs |
| `HostMatrix` | Hosts down, facts across; a cell that isn't what most hosts show is set in ink on `fill`, an asleep host's row dims | `columns`; `rows`, each `host`, `cells` (a string or null per column), `asleep` |
| `HighlightedText` | A passage in its voices: a person's in ink, an agent's or a paste's cool with a dashed underline, an open seam on amber | `source`; `spans`, each `text` and `voice` (`yours`, `theirs`, `open`) |
| `ChoiceGroup` | Pick one: hairlines between option rows, picked row on `fill`, quiet `Recommended` tag | `label`; `options`, each `value`, `label`, `detail`; `value`, a binding; `recommended`, an option's value |
| `MultiChecklist` | Pick any: hairlines between rows, a checkbox per item, and how many are picked | `label`; `items`, each `value`, `label`, `detail`; `value`, a binding |
| `InlineNote` | A field behind the warm solid rule: what the person types is theirs | `label`, the field's prompt; `value`, a binding |
| `ActionBar` | One to three buttons; the first is the primary | `actions`, each `label`, `action` (`{"event": {"name", "context"}}`), `requires` |

Properties not listed are refused. Strings are plain text; ids are strings.
A property with a default may be left out; so may `raised`, `proof`,
`reading`, `metric`, `observed`, `becomes`, `source`, `detail`, `label` on
the two pickers, `recommended`, `asleep` and `requires`.

### Where each part goes

- The **exhibit** draws the state: `LiveProbe`, `MoveDiff`, `HostMatrix`,
  `HighlightedText`. A `Decision` needs at least one; a decision that can't
  draw its state isn't ready to ask.
- **`children`** is the answer: `ChoiceGroup`, `MultiChecklist`,
  `InlineNote`, in the order given, and last the one `ActionBar`.
- Every component other than the root is placed exactly once.

### Writing the parts

- **The ask is one question** the actions answer. No subtitle and no
  rationale paragraph; the reason is in the exhibit.
- **An action's label names the state it leaves** ("Compile the ticked
  rules", "Keep the skill as written"), never the absence of the other. When
  a picker carries the choice, the action commits it ("Set the route") and
  `requires` its binding.
- **`recommended` marks an option; it never preselects one.** The person
  picks.
- **A `LiveProbe` records when it looked.** `observed` is the time of the
  reading, shown as a quiet live `Age` in tabular mono on both Desk and
  Pocket (with the full `Observed …` line in tooltip and accessibility
  metadata) so a stale reading stays visible without prose repetition.
- **`HostMatrix` cells are facts, not verdicts.** Write `1.0.1` or
  `/usr/bin`, not `ok`; the matrix marks what differs.

## Bindings and actions

An input's `value` is `{"path": "/pointer"}`, an RFC 6901 pointer into
`data`. A `ChoiceGroup` writes a string, a `MultiChecklist` an array of its
items' values in the document's order, an `InlineNote` a string. A value
already in `data` at a binding must have that type, and a `ChoiceGroup`'s
must be one of its options.

An action's `context` maps names to values: written as-is, or
`{"path": "/pointer"}` to read the data model when the person presses. A
path with nothing at it reads `null`. `requires` is a pointer that must
hold something (not null, `""`, `[]` or `false`) before the action can be
pressed.

A press sends A2UI v0.9's renderer-to-agent `action` message
(`AgentAction.json`):

```json
{"version": "v0.9", "action": {"name": "route_gpu_browser_checks",
 "surfaceId": "pl-1395-gpu-browser-checks", "sourceComponentId": "answer",
 "timestamp": "2026-12-07T23:20:00Z",
 "context": {"host": "worm", "issue": "PL-1395"}}}
```

The asker learns only what the person pressed and the context the document
declared.

## What a document can't do

- **Run anything.** No field is markup, HTML, script, a style, an image or a
  URL to open. Every string is set verbatim; `Text` never parses it.
- **Leave the catalog.** An unknown component or property, a wrong type, an
  id used twice, a dangling reference or a part in the wrong place refuses
  the whole document. `AgentSurface.Invalid` lists every problem, each
  naming where (`"probe" (LiveProbe): "stat" is not a property of this
  component`), so the asker can fix and resend. A document is never half
  drawn.
- **Grow without bound.** At most 32 components and three actions.

## In an app

```swift
let surface = try AgentSurface(json: bytes)
AgentSurfaceView(surface) { action in
  send(action.json)  // the app routes it back to the asker
}
```

- A newer document with the same `surfaceId` (a probe that read again)
  replaces the drawing and keeps what the person has entered; a new
  `surfaceId` starts fresh.
- The view draws no keyboard shortcuts. An app that has them (Comb's
  ⌘↩ and ⌘⌫) attaches its own.
- Comb's decision reader would map across: its `PersonAnswer` labels become
  the `ActionBar` actions; its recommended answer becomes a `ChoiceGroup`'s
  `recommended`, or comes first in the bar; its marked passages become a
  `MoveDiff` or a `HighlightedText`; its free-text reply becomes an
  `InlineNote`.

Not in schema 1: A2UI's incremental messages (a later `updateComponents`
or `updateDataModel` for part of a surface), layout containers, and any
component outside the table. Each would arrive as a schema or catalog
change here first.

## Examples

| File | Decision | Parts |
|---|---|---|
| [gpu-browser-checks.json](agent-ui/gpu-browser-checks.json) | PL-1395: where GPU browser checks run, from the worm measurement and blade's cards as read on 2026-12-07 | `LiveProbe` with a receipt, `ChoiceGroup`, `ActionBar` |
| [rex-skill-owner.json](agent-ui/rex-skill-owner.json) | PL-1633: who keeps the rex skill current, from all five hosts as read on 2026-12-07 | `HostMatrix`, `ChoiceGroup`, `ActionBar` |
| [dream-prompt-debt.json](agent-ui/dream-prompt-debt.json) | PL-1634: which of comb-dream's rules move into code | `MoveDiff`, `MultiChecklist`, `ActionBar` |
| [grain-seam.json](agent-ui/grain-seam.json) | A seam in this repo: does AGENTS.md's "Rare by design" keep EXCEPTIONS.md's "loudly noted"? | `HighlightedText`, `InlineNote`, `ActionBar` |

`Tests/PolliDesignTests/AgentSurfaceTests.swift` reads all four, checks
every refusal above and the action message, and checks that the table
under Components lists exactly the catalog.
`POLLI_DESIGN_SPECIMEN=<dir> swift test --filter catalogSpecimen` draws
each example in light and dark.
