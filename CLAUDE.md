# Enderal Mods — Spriggit Workspace Guide

> **This file is the most valuable thing in the repo.** It is what a future session reads instead of
> re-deriving these conventions from scratch. When you learn something the hard way — a FormID
> allocation, a record shape that didn't work, a compile import you needed — write it here.
>
> **Keep this file short: it is loaded into every session.** A rule belongs here as a line or two;
> its evidence, worked example and history belong in the `arch-docs/` document it links to
> (`arch-docs/enderal/` for how the game works, `arch-docs/workspace/` for how this repo's tools
> work, `arch-docs/<Mod>/` for one mod). Add the detail there and a one-line rule with a link here.
>
> Facts below marked **[verified]** were checked against this machine's actual Enderal install or
> toolchain on 2026-08-01. Facts marked **[upstream]** come from Mutagen/Spriggit/SureAI source or
> documentation. Anything unmarked is convention, not measurement — treat it as changeable.

## What this is

This is a workspace for authoring **mods for Enderal: Forgotten Stories (Special Edition)** — any
shape they come in: bugfix patches, compatibility patches, ports of Skyrim SE mods, and full
**replacement plugins** that rebuild a third-party mod for Enderal's engine. Each one is developed,
built and released from here, alongside the reference documentation that records how Enderal itself
works.

It is not a modlist and not tied to one. A mod here should be useful to anyone running Enderal SE.

Plugins are decompiled to YAML, edited as text, and re-packed to `.esp`.
**Never hand-edit binary plugins — edit the YAML.**

- Game: **Enderal: Forgotten Stories (Special Edition)**, running on the SkyrimSE engine.
- Spriggit game release: **`EnderalSE`** — *not* `SkyrimSE`. See "Why EnderalSE" below.
- Spriggit package/source: `Spriggit.Yaml.Skyrim`
- Spriggit CLI version: **`0.40.0` — deliberately pinned, do not upgrade** (see below).
- CLI path + all tool paths: `.claude/config/tools.json` (gitignored; see Tooling config below).

### Why `EnderalSE`, and why Spriggit is pinned at 0.40.0

- `GameRelease.EnderalSE` treats `Enderal - Forgotten Stories.esm` as an implicit base master
  alongside the five Bethesda ones. **Keep `.spriggit`, `spriggit-meta.json` and `tools.json`'s
  `spriggit.gameRelease` all reading `EnderalSE`.** Confirmed end to end with 0.40.0. **[verified]**
- **Do not upgrade Spriggit.** 0.41.0 silently drops leveled-list entries that carry COED owner
  data, which is exactly the loot and vendor work this repo does. Before ever unpinning, follow the
  checklist in the doc below (it also needs the .NET 10 SDK).

The Mutagen source, the evidence and the unpin checklist:
[`spriggit-and-reference-trees.md`](arch-docs/workspace/spriggit-and-reference-trees.md).

## Knowledge base (oculory-rag) — search it before answering

If the `oculory-rag` MCP tools are available, use them **before** answering from memory and
before grepping `reference/` by hand:

- **`search`** — the written knowledge base: engine behaviour, record patterns, SPID, Spriggit
  and Mutagen workflow, third-party mod analyses, prior art and design notes.
- **`game_search` / `game_read`** — the decompiled game files themselves: ~331k records and
  ~19k Papyrus scripts, looked up by EditorID, FormID, FormKey or in-game name. Prefer these
  over walking `reference/` by hand; they are indexed and answer in milliseconds.
- Pass `game="enderal"` for this repo. Enderal ships a MODIFIED `Skyrim.esm`, so a
  vanilla-Skyrim answer is often the wrong one.

Cite the doc id or FormKey a claim rests on, and keep the `[verified]` / `[community]` /
`[unverified]` marks honest — retrieved text is evidence, not proof.

These tools are an optional local index. If they are not present, work in this repo exactly as
before: nothing here depends on them.

## Enderal ground truth

> ## ⚠ Enderal SE 2.1.4.4 (installed 2026-10-27) changed the ground under this file
>
> **[verified 2026-11-25 from the installed files; nothing yet verified in game.]** Much of what
> follows was measured on **2.0.12.4**. Where a statement is now wrong it carries a
> **2.1.4.4** note; the full diff is in [`arch-docs/enderal/update-2.1.4.4.md`](arch-docs/enderal/update-2.1.4.4.md). The ones that change how you work:
>
> - **The engine is SSE 1.7.104, not 1.5.97** (`skse64_1_7_104.dll`, SKSE 2.3.1). Every SKSE plugin
>   must be a **1.7.104** build. The 1.5.97 rules in [`install-and-engine.md`](arch-docs/enderal/install-and-engine.md) are now backwards.
> - **The `HEDR` 1.71 ceiling is very probably gone** (1.6+ engines read 1.71) and **BEES is
>   moot**. Both are unverified in game. Keep authoring at 1.70.
> - **Arcane Fever moved into the engine.** `11A4B6` is now a ValueModifier that skips Mental Expert
>   players, and a new `0493DF` covers them at 0.67×. **A taxed heal must carry both.**
> - The stock plugin list lives in **`Skyrim.ccc`** (`plugins.txt` is empty) and adds five
>   header-only plugins (four Creation Club + `_ResourcePack.esl`) whose BSAs are real.
> - **FS no longer round-trips in Spriggit 0.40.0**: its NAVI now has a null FormKey, like `Skyrim.esm`.
> - Scripts: 736 removed, 515 added; `_00E_Game_SkillmenuSC` and both `dgintimidate*` stubs are gone;
>   **448** names now collide with vanilla (was 56). SKSE's `.psc` is no longer shipped loose.
> - The 2.0.12.4 trees are kept at `reference/base-2.0.12.4/` for diffing.

Everything here was read off the installed game, not recalled. The full write-up (install,
masters, the DLC stubs, the stock load order, the archives, the form-version ceiling, BEES, reading
a DLL's exports and bisecting a load crash) is in [`install-and-engine.md`](arch-docs/enderal/install-and-engine.md). What you
need every session:

- **Install:** a separate Steam app with its own engine, not a folder inside Skyrim SE
  (`gameRoot` in `tools.json`; `skyrimSeRoot` is the Skyrim SE install). **SKSE plugins must be
  1.7.104 builds** since 2.1.4.4.
- **Masters:** FS masters only `Skyrim.esm` and `Update.esm`. **Never give a patch you author a
  DLC master**: `Dawnguard.esm`, `HearthFires.esm` and `Dragonborn.esm` are near-empty stubs. The
  engine loads all three anyway, so a third-party plugin that masters one still loads, and its
  references into the stub resolve to nothing.
- **Load order:** the stock list is `Skyrim.ccc` (2.1.4.4): four Creation Club headers,
  `_ResourcePack.esl`, FS, then SkyUI. **SkyUI is built into Enderal**; never let a list install a
  second copy.
- **Archives:** Enderal's content is in `E - *.bsa`; **`E - Update.bsa` loads last and wins**.
- **No Creation Kit and no Papyrus compiler ship with Enderal.** Use Skyrim SE's, pointed at
  Enderal's `Data`.
- **Author plugins at `HEDR` 1.70**, setting `ModHeader.Stats.Version: 1.7` explicitly (Mutagen
  defaults to 1.71). The old 1.5.97 engine silently skipped 1.71 plugins; 1.7.104 very probably
  does not, but that is unproven in game.

## Tooling config (no hardcoded paths)

All tool paths and per-machine settings live in **`.claude/config/tools.json`** (gitignored;
template at `tools.example.json`). Skills load it via `.claude/config/tools.ps1`, which exposes
`$Tools` (e.g. `$Tools.spriggitCli`, `$Tools.papyrusCompiler`, `$Tools.papyrusSource.enderal`,
`$Tools.xedit`) and an `Assert-Tool` guard. **Never reintroduce a hardcoded path into a skill —
change the config instead.**

Note that `gameRoot` is **Enderal's** folder while `skyrimSeRoot` is the **Skyrim SE** folder. They
are separate installs, and several steps need both.

- **An Enderal modlist** (a Wabbajack list, say) installs a full MO2 instance — Enderal copy, mods
  and tools — that can be hundreds of GB. If you keep one under the repo for testing, it is
  gitignored (`/modlist/`, `/downloads/`); point `tools.json` at it wherever it lives.
- With or without a modlist, fill `tools.json` by hand from `tools.example.json`.

## Workflow (round-trip)

```
.esp/.esm  ──serialize──►  YAML (committed)  ──deserialize──►  .esp/.esm
                 ▲                                                  │
                 └──────────── you edit the YAML ◄──────────────────┘
```

Serialize/deserialize commands: see `README.md`. After editing YAML, deserialize and load the plugin
in xEdit (**in `-EnderalSE` mode**) to verify before shipping.

## Folder map

```
src/                       # EVERY mod lives here — one folder per mod
  <PatchName>/
    <PatchName>ESP/        # Spriggit YAML — COMMITTED, source of truth
    Scripts/source/*.psc   # Papyrus source — COMMITTED
    Scripts/compiled/*.pex # COMMITTED via a .gitignore exception (CI can't compile Papyrus)
    tools/*.ps1            # only for REPLACEMENT releases — the generators that rebuild the tree
    cpp/                   # an SKSE plugin's C++ source (QuestJournalOverhaul); its DLL is COMMITTED
                           #   under SKSE/Plugins/ like a .pex — never name this folder skse/ (see below)
tools/cell-render/         # render a cell from its YAML in headless Blender (plan, cut-away, navmesh views)
tools/navmesh-gen/         # bake an interior's NAVM from its Havok collision into the cell YAML
build/                     # build.ps1 + manifest.json (+ a committed FOMOD tree per release that has
                           #   one - none currently do; releases carry "fomod": false)
arch-docs/                 # Enderal reference docs, authoring guide
arch-docs/enderal/         #   how Enderal works, incl. porting rules, install/engine, SKSE+Scaleform
arch-docs/workspace/       #   how THIS repo's tooling works: Spriggit, Papyrus, testing, cell authoring
reference/base/            # gitignored — Enderal/vanilla decompiles + script source, LOOKUP ONLY
reference/mods/            # gitignored — third-party Enderal mods, serialized for lookup
reference/mods/EGO/        #   `-- EGO's .esp + its loose scripts; documented in arch-docs/EGO/
modlist/                   # gitignored — an installed MO2 instance for testing, hundreds of GB
papyrus-source/            # gitignored — spare slot for unpacked .psc trees (see reference/base)
```

> **Two shapes of release live here.** Most are **patches**: a small plugin of overrides that masters
> the mod it fixes. A few must be **replacements**: the third-party plugin itself, rebuilt with our
> changes and shipped under its *original filename* so its BSAs keep loading. `Apocalypse` is a
> replacement, forced by the form-version ceiling ([`install-and-engine.md`](arch-docs/enderal/install-and-engine.md)) — its `src/Apocalypse/ApocalypseESP/` holds
> **all ~3,890 of Enai's records**, not just our edits, because that is what the build deserializes.
> A replacement is only legitimate when the author's permissions allow modification and re-upload,
> and it must ship credit in the plugin header, the FOMOD and the mod page. Its `tools/` folder holds
> the scripts that regenerate the tree against a new upstream version — without those, an update
> means redoing the analysis from scratch.

`src/` is the only place mod content goes, and it holds as many mods as you like. Each gets its own
`src/<PatchName>/` folder and its own `build/manifest.json` release entry; the `/mod-new-plugin`
skill sets both up.

### What's in `reference/base/` (built 2026-08-01, ~0.9 GB, gitignored)

Regenerate any of these with `/spriggit-decompile-reference`; the script trees are plain unzips.
**Grep these instead of guessing a FormKey or a script signature.**

| Folder | Source | Contents |
|---|---|---|
| `Skyrim/` | `Skyrim.esm` | **2.1.4.4: 86,723 records** (FS 14,944, Update 860; the 2.0.12.4 trees are at `reference/base-2.0.12.4/`). **87322 records — this is BASE ENDERAL, not vanilla Skyrim.** Start here for base-game content |
| `EnderalFS/` | `Enderal - Forgotten Stories.esm` | 14061 records across 86 types — the FS expansion, overriding the above |
| `Update/` | `Update.esm` | 404 records |
| `SkyUI_SE/` | `SkyUI_SE.esp` | 8 records (SkyUI is built into Enderal) |
| `Dawnguard-stub/`, `Dragonborn-stub/`, `HearthFires-stub/` | the DLC ESMs | **1–2 records each — they are empty stubs** (see "Masters" under Enderal ground truth) |
| `SkyrimReal/`, `UpdateReal/`, `DawnguardReal/`, `HearthFiresReal/`, `DragonbornReal/` | the **real** Bethesda masters from `skyrimSeRoot` | 853721 / 14032 / 93218 / 17480 / 176956 records. **What Bethesda actually had at a FormID** — the other half of every port audit (see below) |
| `EnderalScripts/source/scripts/` | `ScriptsEnderal.zip` | **4808 real `.psc` in 2.1.4.4** (5029 in 2.0.12.4) from SureAI — not decompiles |
| `SKSEScripts/` | `Data/Source/Scripts` | 74 SKSE-extended vanilla types |
| `VanillaScripts/Source/Scripts/` | Skyrim SE `Scripts.zip` | 14301 `.psc` **plus `TESV_Papyrus_Flags.flg`** |

`tools.json`'s `papyrusSource` points at the three script trees here, so the compiler and the
lookup copies are the same files — there is no second copy to drift.

> **Serialize the REAL Bethesda masters too** (`SkyrimReal/` and the rest): you need both trees
> to tell a **dead**, **renamed** or **drifted** ported FormID apart. `reference/base/Skyrim/`, and
> since 2.1.4.4 `EnderalFS/`, fail Spriggit's round-trip check on a null-FormKey NAVI; the trees are
> still complete for lookup, and we never deserialize them. Detail:
> [`spriggit-and-reference-trees.md`](arch-docs/workspace/spriggit-and-reference-trees.md).

**An empty `build/manifest.json` is legal.** With `"releases": []` the build reports "nothing to
build" and exits 0 rather than failing, so the repo stays green even with nothing to ship. Today it
carries twelve releases — `Dijaam Dialogue Fix`, `Apocalypse - Enderal Patch`, `Relentless Sword - Enderal Conversion`,
`Biggie Traits - Enderal Conversion`, `Triumvirate - Enderal Conversion`, `Master Tomes - Sunfire's Light`, `Master Tomes - The Writing on the Wall`, `Master Tomes - The Hollow Man`,
`Quest Journal Overhaul - Enderal Conversion`, its `Knotwork Version`, `Enderal Knotworks` and `Enderal Knotworks - Knotwork Version`. A release may have **`"plugins": []`** and ship only
`assets` (the QJO conversion does); the build handles that with no special case.

## Guardrails — how to work in this repo

These are distilled from real failures in this workspace's lineage. They cost test cycles to learn.

1. **Ground-truth before claiming.** Do not conclude a patch is or isn't needed, or that a record
   does what its name suggests, from the name alone. Read the serialized record, trace the
   FormKeys, and **show the evidence alongside the verdict**. If a mechanic depends on a third-party
   mod's compiled script, read that script's decompiled source — data-driven parts extend to your
   records, hardcoded index checks do not.
2. **Assume nothing transfers from Skyrim.** Enderal reuses the engine and almost none of the
   design. Progression, crafting, lighting, economy and the perk UI are all Enderal's own (see
   "How Enderal differs" below). A pattern that is correct for Skyrim modding is a *hypothesis* here
   until you have read Enderal's record or script.
3. **Prefer a proven archetype to an invented mechanism.** Read
   `arch-docs/enderal-record-patterns.md` first. The engine fails silently: an inert record produces
   no error, so an invented mechanism costs a full build-deploy-launch-test cycle to disprove.
4. **Copy records verbatim; never retype hex.** When basing a record on an existing one, copy the
   file and edit the fields that differ. Hand-transcribing `Data:` blobs has produced odd-length hex
   that fails the build, and dropped array entries that fail silently. Prefer a script over
   retyping. Re-check array lengths after any edit.
5. **A patch's job is to forward, not to author.** The commonest patch bug is not a wrong value —
   it is an override that carries *your* change and silently reverts someone else's. Before
   overriding a record, look at every plugin in the list that already touches it and confirm the
   winning version of every field you are not deliberately changing.
6. **Ask for paths; don't hunt for them.** Install locations, modlist names, MO2 folders and mod
   names live in `tools.json` or in the user's head. Read the config or ask — filesystem-searching
   for them wastes time and lands on the wrong candidate.
7. **Verify the deploy target before blaming the records.** A mod in a wrongly-named MO2 folder is
   invisible; the game runs fine and the change simply isn't there. The `mod-deploy` skill checks
   this. Rule out "never loaded" before debugging "loaded but broken".
8. **A clean build is not a working patch.** Deserialize, xEdit and the Papyrus compiler all passing
   proves it *builds*. Only launching Enderal proves it *runs*. Say which of the two you have
   actually established.
9. **Recompile and re-commit `.pex` whenever a `.psc` changes.** CI cannot run the Papyrus
   compiler. `build/build.ps1` fails on a *missing* `.pex` but cannot detect a *stale* one.
10. **PowerShell 5.1 is the target** for build scripts and skills: `Set-StrictMode` is on, there is
    no `&&`/`||`, no ternary, no null-coalescing, and no built-in YAML parser. Write `-Encoding utf8`
    explicitly when a file will be read by other tools. Two further traps when bulk-editing YAML:
    - **The Spriggit YAML is CRLF, so `$` in a multiline regex does not match.** `'(?m)^Foo: bar$'`
      silently fails on `Foo: bar\r\n` because `$` anchors before `\n` and the `\r` is in the way.
      Use `(?=\r?$)` or drop the anchor. **[verified]** — this cost a full pass on the Apocalypse
      recipes and it fails *silently*, so always assert the replacement count and throw on zero.
    - `Join-Path` takes **two** arguments in 5.1; `Join-Path $a $b $c` is a parameter-binding error.
      Nest the calls.
11. **Bulk record edits should be scripted, verified by count, and re-validated after.** When a patch
    touches dozens of records, generate them from `reference/` with a script that *asserts* what it
    changed (entry counts before/after, every intended replacement matched at least once) and fails
    loudly otherwise. Then re-resolve every FormKey the patch emits against the serialized masters —
    that catches the dangling references xEdit would, without needing the mod installed. Note
    `000014:Skyrim.esm` (PlayerRef) is **absent from `reference/base/Skyrim/`** despite being valid
    and used by 77 of Enderal's own recipes, so allow-list it rather than chasing it. **[verified]**

12. **A replacement plugin's tree must be reproducible from its `tools/` alone — and the only
    way to know is to WIPE IT AND RE-RUN.** A conversion decision that lives only in the tree is
    lost at the next upstream bump; of the four that bumping Apocalypse found, two built clean and
    shipped wrong. **When you fix a ported record by hand, the fix is not done until it is a script
    that asserts what it changed.** A regeneration means deleting the tree first, and a rename pass
    must scan every record group. Case study: [`guardrail-case-studies.md`](arch-docs/workspace/guardrail-case-studies.md).

13. **Find the reproduction that does NOT involve your code before you debug your code.** Ask
    first for the two tests that bound the search: does reloading a save mid-effect fix it (then
    no record is wrong), and does the console reproduce it with no mod script running (then no
    script is)? Compare the broken feature with a working sibling, turn Papyrus logging on early
    and read it for your own script too, and withhold rather than work around a fault outside the
    mod. **Two proven archetypes agreeing on a mechanism is evidence about the mechanism, not that
    it is THIS bug**; revert a fix that fails its test. Case study (Triumvirate's Force of Nature,
    three fix attempts): [`guardrail-case-studies.md`](arch-docs/workspace/guardrail-case-studies.md).

## FormKey discipline

- **New** records use the patch plugin's own name as the FormKey suffix: `<hex>:<PatchName>.esp`.
- **Overrides keep the defining master's suffix** — that is how you tell at a glance which records
  you invented and which you are modifying:

  | Suffix | Means |
  |---|---|
  | `:Enderal - Forgotten Stories.esm` | a record Enderal itself created — **71%** of its records |
  | `:Skyrim.esm` / `:Update.esm` | a vanilla FormID. May be untouched vanilla, **or Enderal content sitting on an overridden vanilla record** — see below |
  | `:<SomeMod>.esp` | overriding a third-party list mod — check *its* load position |
  | `:<PatchName>.esp` | a record this patch invented |

> **`Skyrim.esm` in Enderal's Data folder is not Skyrim — it *is* base Enderal.** **[verified]**
> Enderal ships a wholesale replacement: **191,827,554 bytes** (vs 249,753,412 for the real SSE
> file), author `mcarofano` in the TES4 `CNAM` (not Bethesda), **12,223 `_00E_`-prefixed records**,
> **no Tamriel worldspace** — Enderal's overworld is `Vyn`. All nine base memory-tree perk FormLists
> (`BastionPerks` `06686B:Skyrim.esm`, …) live in it.
>
> So the two plugins are: **`Skyrim.esm` = base Enderal** (author `mcarofano`) and
> **`Enderal - Forgotten Stories.esm` = the FS expansion** (author `Niseam`). Of the FS plugin's
> 9566 records, **28.7% (2749) carry `:Skyrim.esm` FormKeys — that is FS overriding base Enderal**,
> not touching anything of Bethesda's.
>
> Consequences: `reference/base/Skyrim/` is **Enderal content, not vanilla lookup material**; a
> `:Skyrim.esm` suffix means "base Enderal"; and a FormID copied from a Skyrim wiki will not resolve
> to the same record. The engine-hardcoded IDs (`000014` PlayerRef, `000039` GameDaysPassed,
> `000010` MapMarker) are still safe. Full detail in
> [`arch-docs/enderal/plugin-architecture.md`](arch-docs/enderal/plugin-architecture.md).

- **Master order in `RecordData.yaml`** is load order:
  `Skyrim.esm`, `Update.esm`, `Enderal - Forgotten Stories.esm`, then any third-party plugin you
  override, in list order.
- **ESL (`Small`) plugins are constrained to FormIDs `0x800–0xFFF`.** Patches should almost always
  be ESL-flagged — a list carries a lot of them and the 254-plugin limit is real. Note that
  *overrides consume no new FormID*, so an ESL patch can override thousands of records and still
  only need a handful of the 2048 new-record slots.
- Allocate a **contiguous block per feature** for readable diffs.
- ALWAYS grep the whole workspace (your patch folders + `reference/`) for a hex FormID before
  assigning it — use the `formkey-check` skill.

### Allocations in use

Each mod's own ESL block. Overrides are not listed — they consume nothing. `Apocalypse` is a
*replacement plugin* rather than a patch and allocates in its host's space instead; the row says so.
An ordinary ESL-flagged patch takes `0x800–0xFFF`, as `RelentlessSword` does.

| Mod / plugin | Block | Contents |
|---|---|---|
| `Apocalypse` → **`Apocalypse - Magic of Skyrim.esp`** | `0x1C1E71–0x1C1E7B` | **Not an ESL block.** This release *replaces* Enai's plugin rather than patching it (see the form-version ceiling in [`install-and-engine.md`](arch-docs/enderal/install-and-engine.md)), so new records are allocated in **Apocalypse's own FormID space**, just past its highest own ID `1C1E70`. `1C1E71–75` `ZP_Apoc_Tomes_R000/R025/R050/R075/R100` — one LeveledItem per spell rank; `1C1E76` `ZP_Apoc_Scrolls`; `1C1E77–7B` the Riverville Shrouded Mage (NPC, vendor faction, chest, and the two refs placed in `FlusshaimTavern`). Enai's own IDs reach `1C4D39`, so this block sits in a gap he skipped. ~3,890 records, full ESP, no ESL flag |
| `RelentlessSword` → **`Relentless Sword - Enderal.esp`** | `0x800–0x827` | `800–806` statics (1st-person models), `809–80F` weapons, `811–81F` forge + temper recipes (**johnskyrim's original offsets, preserved for traceability** — that is why the block has gaps and is not densely packed), `820–825` dismantle recipes (new here), `826` the crafting blueprint MiscItem, `827` its placed reference in Riverville Temple. 44 records, ESL-flagged. Overrides only `FlusshaimTemple 015282:Skyrim.esm` and `_00ETraderCraftingPlansC 148ABE:Skyrim.esm`, both forwarded from the **Forgotten Stories** versions |
| `SunfiresLight` → **`Master Tomes - Sunfire's Light.esp`** | `0x800–0xD5F` | *Master Tomes: Sunfire's Light*, Light Magic (prefix `_SFL_`, epic WD-113). ESL; masters Skyrim and FS only. `D60–FFF` is unused here and free. **Burned, never reuse:** `8A2–8A4`. Per-ID map: [`formid-allocations.md`](arch-docs/MasterTomes/formid-allocations.md) |
| `WritingOnTheWall` → **`Master Tomes - The Writing on the Wall.esp`** | `0xD60–0xFFF` | *Master Tomes: The Writing on the Wall*, Elementalism (prefix `_TWW_`, epic WD-113). ESL; **masters the EAM monastery mod**. Free: `800–D5F` (widen the block check in `verify-tww.ps1` before using it), `DA8–DAF`, `F55`, `FFE`, `FFF`. **Burned, never reuse:** `D6D`, `DBE`, `DBF`, `DC2`, `DC3`, `D72`, `D76`, `D77`, `DD4`, `DD5`, `DD6`, `DDF`, `DF9`, `E0C`, `E20–E22`, `EB9`, `EBD`, `EC0`, `ECB`, `EEF`. The per-ID map, with what has been seen in game, is in [`formid-allocations.md`](arch-docs/MasterTomes/formid-allocations.md): **record new IDs there.** `src/WritingOnTheWall/tools/tww-common.ps1` holds the table and `verify-tww.ps1` fails on an ID outside it. Named *The Silent Cloister* (`_TSC_`) until later on 2026-12-27; never published under that name. The two were one plugin, `Master Tomes.esp`, until 2026-12-27; both override the `Vyn` WRLD and its persistent cell with refs of their own only |
| `HollowMan` → **`Master Tomes - The Hollow Man.esp`** | `0x800–0xFFF` | *Master Tomes: The Hollow Man*, Entropy (prefix `_THM_`, epic WD-113). ESL; masters Skyrim and FS only. IDs in `src/HollowMan/tools/thm-common.ps1`; design in [`design-entropy.md`](arch-docs/MasterTomes/design-entropy.md). Works in game, not voiced |

> **`Enderal - Forgotten Stories.esm` survives as a declared master.** It is an *implicit* base
> master under `GameRelease.EnderalSE`, so there was reason to fear Mutagen would drop it from the
> written master list and leave `:Enderal - Forgotten Stories.esm` FormKeys dangling. It does not:
> `src/RelentlessSword/`'s small ESL plugin builds with `MAST Skyrim.esm` + `MAST Enderal - Forgotten
> Stories.esm`, and its `02F336` references resolve at master index **1**. **[verified]** So a patch
> may reference FS records freely — just declare the master and confirm it in the built header.

## Papyrus toolchain

Scripts go through extract → decompile → edit → compile → package. Use the matching skills; the
`papyrus-script-engineer` subagent handles decompiled-source cleanup and compile-error fixing.

**Tool paths:** all resolved from `.claude/config/tools.json` — do not hardcode.

| Step | Tool | Config key |
|------|------|------------|
| Extract `.bsa` | `bsab.exe`, or `BSArch64.exe` (see below) | `$Tools.bsab` / `$Tools.bsarch` |
| Decompile `.pex`→`.psc` | `Champollion.exe` | `$Tools.champollion` |
| Compile `.psc`→`.pex` | `PapyrusCompiler.exe` (from Skyrim SE) | `$Tools.papyrusCompiler` |
| Open Creation Kit | `CreationKit.exe` (from Skyrim SE) | `$Tools.creationKit` |

> **`bae.exe` has no usable CLI — do not reach for it.** **[verified]** It rejects `-e`,
> `--extract` and even `--help` ("Unknown option"); the `extract` string in the binary is a Qt slot
> name, not a command-line option. It is GUI/drag-and-drop only. When `bsab` is not installed, use
> **`BSArch64.exe unpack "<archive.bsa>" "<outdir>" -mt`** (bundled in xEdit's folder,
> `$Tools.bsarch`) — it is the reliable headless extractor here. Note it **requires the output
> directory to already exist** and fails with "Folder does not exist" otherwise.

### The import path is first-wins, and Enderal must be first

**[verified]** `PapyrusCompiler.exe`'s `-i` path is **first-wins**, and 448 script names exist in
both Enderal's and vanilla's trees (2.1.4.4). Compile against the wrong copy and the script builds
on vanilla signatures and fails at runtime. Always:

```
-i="<papyrusSource.enderal>;<papyrusSource.skse>;<papyrusSource.vanilla>;<importDirs...>"
```

Do not paste the order from SureAI's `How to modify Enderal scripts.txt` into `-i`: it lists
precedence (last wins). `TESV_Papyrus_Flags.flg` comes from the vanilla tree. **`_00E_` scripts are
Enderal's**: patch by adding your own script, not by shipping an edited `_00E_` file. Where the
three trees come from and the evidence: [`papyrus-toolchain.md`](arch-docs/workspace/papyrus-toolchain.md).

**Per-project import dirs** — persist in `tools.json`'s `importDirs` array (the `papyrus-compile`
skill appends them to `-i` after the three trees). Record each one here as you discover it:

| API / framework | Source `.psc` dir |
|-----------------|-------------------|
| _(none yet)_ | Add SkyUI/MCM, PapyrusUtil, etc. here when a patch's script needs them. |

### Creation Kit against Enderal

The CK is only needed for asset work and for the compiler binary — **all record editing here happens
in the Spriggit YAML**, so most sessions never open it. If you do:

- Use the **Skyrim SE** CK (`$Tools.creationKit`), pointed at Enderal's `Data`.
- `bAllowMultipleMasterLoads=1` must be set in `CreationKit.ini` (already set on this machine
  **[verified]**) — without it the CK refuses to load an ESP on top of an ESM chain.
- The CK's `sResourceArchiveList` lists the *Skyrim* BSAs; it does not know about `E - *.bsa`, so
  Enderal assets will be missing in the render window unless you add them.

### SKSE plugins and Scaleform menus (learned on Quest Journal Overhaul, 2026-12-20)

The rules; the full notes, with evidence, the knotwork frame table and the FFDec traps, are in
[`skse-and-scaleform.md`](arch-docs/enderal/skse-and-scaleform.md).

- **SKSE plugins must be rebuilt for 1.7.104** on CommonLibSSE-GG, copying EnderalSE.dll's own
  build (`Data/SKSE/Plugins/fs_src.zip`), **`ENABLE_SKYRIM_VR ON` included**: with it OFF, `IsDead()`
  and `IsInFaction()` say true for everyone. **Read that source before writing a hook**: EnderalSE.dll
  already hooks the journal.
- **A committed DLL can go stale like a `.pex`.** `cpp/build.cmd` records its provenance;
  `tools/04-dll-provenance.py` checks it before a commit.
- **Never name a C++ folder `skse/` beside an `SKSE/` release folder**: Windows makes them one.
- **Enderal ships its own `quest_journal.swf` (SkyUI 6.11).** Port a mod's script edits into it
  rather than shipping the mod's copy. Edit SWFs with JPEXS FFDec (`$Tools.ffdec`) through a
  `swfpatch.py`-style generator that proves only the intended scripts changed.
- **Sort quests by SureAI's `Filter:` folder, not by quest type**: Enderal reuses the vanilla
  types for unrelated questlines. Enderal never redrew the Skyrim quest emblems.
- **Enderal finishes quests with objectives still open**; only an explicitly failed objective
  means failure. Enderal has **no misc objectives**.
- **Test a UI change against the longest titles**: fixed-width Scaleform fields clip them.
- **A vision of the past** (a ghost acting out what happened, with SureAI's flashback effect): the
  `enderal-vision` skill.
- **Voicing an NPC, or redoing a line or a pronunciation**: the `enderal-voice-lines` skill (Artlist
  text-to-speech, Enderal name respellings, `.fuz` conversion).
- **A shop that closes at night**, trespass lines, an NPC who won't talk after hours: the
  `enderal-shop-hours` skill.
- **A Nexus mod page's description** (write, restyle, put on the page through Chrome): the
  `nexus-description` skill.
- **A creature entry for the Bestiary conversion** (filters, loot, text, test commands, reading the SKSE/SPID/KID logs): the
  `bestiary-entry` skill; its pictures, poses and centring: the `creature-render` skill; the
  `bestiary-lore-writer` and `creature-render-reviewer` agents write the text and check the renders.
  **SPID string filters also match an NPC's templates**, and **KID 5.0.1 reads only `Data\KeywordItemDistributor`**.
- **Changing or rebuilding a DLL**, which event fires for what in Enderal, or looking inside
  `SkyrimSE.exe` by Address Library id: the `skse-plugin` skill.
- **New or redrawn UI emblem art** (knotworks, header emblems, icons): the `ui-emblem-art` skill
  (Artlist concepts in the UI's own ink style, fitting with `tools/ui-art/`, tracing into the SWF); the
  `ui-art-reviewer` agent checks size and legibility against the sibling frames.

## Testing

**Look before you launch.** `py tools/cell-render/render_cell.py <cell RecordData.yaml>` renders a
cell from the YAML in headless Blender: a section plan with a coordinate grid, the navmesh over it,
cut-away views from the four diagonals, and `--look-at <ref>` close-ups. It checks a layout (which
way a piece faces, what overlaps, where the navmesh breaks) in seconds; it says nothing about
lighting or scripts. See `tools/cell-render/README.md` and the `cell-render` skill; the
`cell-visual-reviewer` agent reviews a room for placement defects, and the `navmesh-engineer`
agent builds and repairs navmeshes. After `01-workshop-cell.ps1` the
workshop regenerates in the order **01, 03, 02, 06, 07, 08** (then 09 if Talia's records matter).
**To check a deployed plugin in the real
Creation Kit** (navmesh intact, walkable, schedule kept, load warnings): the `ck-check` skill, or the
`ck-inspector` agent. **For a navmesh, use
`tools/navmesh-gen/`**: it builds one from the room's real collision (stairs, lofts, doorways) and
writes it into the YAML, and its debug view shows why two parts of a room do not join.

MO2 instances under `$Tools.modlistsRoot`, or a single instance at `$Tools.modlistRoot`.
Use the `mod-deploy` skill rather than copying by hand.

**xEdit must run in Enderal mode:** use a copy named `EnderalSEEdit.exe` or pass **`-EnderalSE`**.
**[upstream]** Plain SSEEdit mode reads the Skyrim game folder and INI and will not see Enderal's
plugins at all. Pass the switch yourself — there is no skill that does it for you.

> **A quest flag does not gate a quest script.** Clearing `StartGameEnabled` still runs its
> `OnInit`. To stop a ported mod's script doing work, make the work empty (clear what it iterates),
> and grep the mod's whole script set for every entry point first.

### Papyrus logging and crash logs: the INI that counts is MO2's, and the logs land in SKYRIM's folder

- **Papyrus logging:** set `bEnableLogging=1` **and** `bEnableTrace=1` in the `[Papyrus]` section
  of the **MO2 profile's** `Enderal.ini` (profiles set `LocalSettings=true`), not the Documents
  copy. Turn both back to `0` afterwards.
- **Every log** (`Papyrus.0.log`, `skse64.log`, `EnderalSE.log`, `crash-*.log`) is written under
  `Documents\My Games\Skyrim Special Edition\`, not Enderal's folder.
- In a crash log read `PLUGINS: Total:` first: `0` means it crashed while loading files, so
  suspect plugin headers and masters before records.
- **The game crashed and there is no `crash-*.log`:** the `crash-dump` skill reads Windows' own dump and says
  whether our DLL was involved.

Detail: [`testing-and-logs.md`](arch-docs/workspace/testing-and-logs.md).

---

# This repo

## What ships here

Enderal SE mods of any shape, each in its own `src/<ModName>/` folder with its own
`build/manifest.json` release entry. Three shapes recur:

| Shape | When | Example |
|---|---|---|
| **Patch** | A small plugin of overrides that masters the mod it fixes, or Enderal's own ESM. The default. | a bugfix or compatibility patch |
| **Replacement plugin** | The third-party plugin itself, rebuilt with our changes and shipped under its *original filename* so its BSAs keep loading. Only legitimate when the author's permissions allow modification and re-upload, and it must credit them in the plugin header and on the mod page. | `Apocalypse - Magic of Skyrim.esp` |
| **New content** | A plugin that adds rather than fixes — gear, a quest shortcut, a system. Held to the same bar: it should read as something Enderal could have shipped. | — |

Currently released:

| Mod | Plugin | What it is |
|---|---|---|
| `Apocalypse` | `Apocalypse - Magic of Skyrim.esp` | Enai Siaion's spell pack, converted for Enderal — form version lowered to 1.70, Elder Scrolls proper nouns renamed, and distribution rebuilt onto Enderal's own vendor and loot lists. A **replacement plugin**; see the form-version ceiling in [`install-and-engine.md`](arch-docs/enderal/install-and-engine.md) for why it cannot be a patch |
| `RelentlessSword` | `Relentless Sword - Enderal.esp` | johnskyrim's *Relentless Sword SE* rebuilt for Enderal: clean masters (his plugin masters the three DLC stubs), shadowsteel-tier stats, blueprint + Handicraft-50 gating instead of a Skyforge recipe that could never fire, and FS-style dismantle recipes. **New content shipped as a standalone plugin, carrying no assets** — the player installs his mod for the meshes and disables his ESP |
| `BiggieTraits` | `Biggie Traits.esp` | Shazdeh's Fallout-style trait system, converted for Enderal — form version lowered to 1.70, DLC masters dropped, and the traits with no Enderal target removed (the five Skyrim city houses, standing stones, Divine shrines, shouts, vanilla perk points). 30 of 38 traits survive. A **replacement plugin**; its generators live in `src/BiggieTraits/tools/` |
| `Triumvirate` | `Triumvirate - Mage Archetypes.esp` | Enai Siaion's five mage archetypes (75 spells), converted for Enderal — DLC masters dropped, Elder Scrolls nouns renamed, and distribution rebuilt from a script that made 76 calls against absent Skyrim receivers onto one Enderal merchant per archetype through SureAI's `*_CustomMerchandise` hooks (Sister Envy for Shadow; the Warlock split between the sisters Aurora Leklerk, Entropy + Psionics, and Tarhutie, Elementalism; Torius Flameling for Druid + Shaman + Cleric). **The Entropy and Psionics lines are kept off merchants** (those schools are illegal in Enderal): Druid/Shaman Entropy is stashed once in the Expert-locked room of the House of the Apothecarii (`_00E_NQ29_BossChest` `14BECE`, the plugin's one container override), and Cleric Psionics in a new chest of its own (`4C0D60`, placed as `4C0D61` by overriding FS's `FSSuntempleYeroCave` cell) at Yero's unholy altar; both are `$script:TvrStashes`. **Torius's and Tarhutie's hooks were shared with Apocalypse 1.3.0** (the later-loading plugin wins); Apocalypse 2.0.0's redistribution moves off both, and its `verify-vendor-reachability.ps1` now fails if any hook is shared with Triumvirate. A **replacement plugin** (its two BSAs are named after the plugin); generators in `src/Triumvirate/tools/` |
| `QuestJournalOverhaul` | **no plugin** (SKSE DLL + Scaleform) | jpsteel's *Quest Journal Overhaul* (GPL-3.0, Nexus SSE 141295) converted for Enderal: the DLL rebuilt for 1.7.104, QJO's hooks ported into **Enderal's own** `quest_journal.swf`, quests in four sections (Main, Companions, Guilds, Side; the bounty quests sit in Side since 2026-12-22, keeping their purse knotwork) routed per quest from SureAI's journal `Filter` folders, the Skyrim hold/province banner replaced by the quest's difficulty (a chess piece, pawn to queen, with VERY EASY to HARD, read off SureAI's `(*)`–`(****)` objective marks by the menu alone; `(*****)` is ours, for other mods' quests: a king and VERY HARD; unmarked quests keep it empty), QJO's "finished = failed" rule fixed, failed quests (which the engine's journal drops) listed under Failed by the DLL, one Enderal emblem per section (the Holy Order eye and sword, two ravens around a heart, banner, plain, coin purse; new traced knotworks for the Golden Sickle, Rhalâta, Calia and Jespar quests, a barred arena gate for Blood and Dust alone (it only names the Rhalâta at its end), the Enderal logo for side quests, an open book with its pages blowing away for the collection quests and the Misc screen, a guild banner on the Guilds header and a dagger-stabbed coin purse for bounties, an hourglass on Completed and a shattered one on Failed), long titles shrunk to fit, and the open objectives of Enderal's four collection quests (NQ02, NQ25, NQ29, NQ36; not FS_NQ10) listed on the Misc Objectives screen instead of Side Quests, by the menu alone, with no quest retyped (WD-129; hidden while empty). A **standalone conversion** (the user does not install the original); the GPL text and our source link ship in the archive. All of it worked in game on Basenderal 2026-12-20, gamepad and Show on Map included; merged to main (PR #15). Not on Nexus yet: the mod page's permissions are open, and jpsteel never answered our message; credit him on the page (user, 2027-01-01). Generators in `src/QuestJournalOverhaul/tools/`. The quest page wears **Enderal's own journal look** since 2026-12-23 (user; QJO's black page and the matching Stats/System restyle are gone): 02 writes a half-made page to `base/` (gitignored), and two scripts dress it, `08-dress-menu.py` (Enderal's frame, the released file) and `07-build-veldun.py` (the **Vel'dun UI** patch in `veldun/`, gitignored and with no manifest release for the same reason as the Knotworks one below). **After 02 re-run 08 and 07; after 06 re-run both; after 01 re-run 07.** Since 2026-12-31 08 also builds the **Knotwork version** (`knotwork/`, a manifest release of its own), where Jelidity's Knotwork picks each quest's piece from Enderal Knotworks' INI, and the Vel'dun patch works the same way: it now **requires Enderal Knotworks' Vel'dun patch**, so re-run 07 after that mod's `02`. Both worked in game 2026-12-31 |
| `Bestiary` | `Dragonborns Bestiary.esp` | jpsteel's *The Dragonborn's Bestiary* (Nexus SSE 123521, GPL-3.0) converted for Enderal: a menu of creatures met, with kill and summon counters. Epic WD-131. **Standalone** (WD-143: the original must be disabled); the nine-entry MVP works in game 2027-01-01. **Full roster since (WD-133, WD-134, WD-135): 251 pages, hostile people, summon-only creatures, bosses and fightable story characters included; every way to unlock a page works in game (2027-01-02), the pages themselves are spot-checked; only nine have pictures.** His SWFs, translations, INI and Papyrus API ship unchanged; his plugin keeps its name and FormIDs, at `HEDR` 1.70 and without the DLC masters (nothing used them); the DLL is rebuilt in `cpp/` with these changes: summoning staves and a Phasmalist's apparitions count as summons (WD-139); pressing Activate at a peaceful animal unlocks it, also from beyond the game's own activate range (WD-142); the Lycanthrope's wolf form is counted through SureAI's mod event, since no spell cast by the player starts it (WD-140); learning a summon unlocks its page, as a spell tome opens no book menu (WD-141); it skips `list_only` files (a family's list name), a faction member's death counts with no killer recorded (Perversions die by `Kill(None)`), and the intro lock is gone, since the original waits for Skyrim's intro quest `MQ101`, which **Enderal keeps running at stage 10 for good**, so its menu never opened. Entries, SPID and KID files are generated from `data/entries.json`: `tools/01-build-entries.py` (works out the SPID filters from display names; loot, resistances and weaknesses come from the records through `loot.py`, since WD-136), `00-census.py` (every NPC, where placed), `02-render-creatures.py` (Blender renders) and `04-check-entries.py` (checks the result from the raw records). See its [README](src/Bestiary/README.md) |
| `DijaamDialogueFix` | `Enderal - Dijaam Dialogue Fix.esp` | Base-game bugfix: Dijaam's unfinished line `139D04` (German text, noise for a voice) borrows the recorded `139D39` through `ResponseData`. One override, no new FormIDs, no assets. Works in game; see its [README](src/DijaamDialogueFix/README.md) |
| `EnderalKnotworks` | **no plugin** (Scaleform) | The QJO conversion's nine quest knotworks on Enderal's **own** journal, for players who do not use QJO; one `quest_journal.swf`, never installed beside QJO's. `tools/01-build-journal.py` READS QJO's `art/`, tracing code and `enderal.json`, so **re-run it (and `02`) after redrawing a knotwork or re-pointing a quest there**. `02-build-veldun-knotwork.py` builds the **Vel'dun UI Enderal** patch (`veldun/`) through Jelidity's **Knotwork** mod; worked in game 2026-12-23: our pieces on IDs 37-45 of Vel'dun's `jelidity/knotwork.swf`, and `enderal-knotworks.ini` giving each quest its ID. Since 2026-12-29 its pieces end in Vel'dun's slanted fan of cords instead of our square bracket (`tools/slant.py`, whose cut points are per piece: **check them after redrawing a knotwork**); worked in game the same day. Since 2026-12-31 six of its nine pieces (all but Jespar, Bounty and Dust Pit) are Nithog's own SVGs from `nithog/` (gitignored, so not recoverable from git), placed as drawn by `02`'s `REDRAWN`: redrawing our art no longer changes those six. FFDec silently drops the rest of an SVG path at a number like `1e-05`: write plain decimals. It is an optional file on our Nexus page (Enderal SE 1229) since 2026-12-23, with Nithog's (Vel'dun's author) permission. Its SWF is Nithog's, on Jelidity's art, with our pieces added, so it stays gitignored and has no manifest release (this repo is public, and a tag publishes every release): zip `veldun/` by hand for Nexus. `03-build-knotwork.py` (**re-run after 01**) builds the optional file for other UIs that support Knotwork (`knotwork/`, in the manifest and on Nexus; worked in game 2026-12-23 on Knotwork's own journal) from our pieces and Enderal's stock ones, with nothing of Jelidity's. `tools/quest_journal.veldun.sha256` stays: QJO's `07` pins Vel'dun's journal with it. How it picks a piece without a DLL: [`skse-and-scaleform.md`](arch-docs/enderal/skse-and-scaleform.md). The stock-journal version worked in game on Basenderal 2026-12-22 |

> **B612 is deliberately NOT shipped here.** It is a dependency of Biggie Traits and its `b612.esp`
> is form version 1.71, so a conversion was written — and then dropped, because **BEES** loads the
> stock plugin unchanged (see the form-version ceiling in [`install-and-engine.md`](arch-docs/enderal/install-and-engine.md)). Requiring an SKSE plugin the user
> already has beats maintaining a rebuild of someone else's mod forever. Use B612 as its author
> ships it.

### Where the documentation is

| Read this | For |
|---|---|
| **[`arch-docs/enderal/`](arch-docs/enderal/)** | **How Enderal actually works** — documents mined from the serialized plugins and SureAI's own source. Start with [`plugin-architecture.md`](arch-docs/enderal/plugin-architecture.md); [its README](arch-docs/enderal/README.md) indexes the rest. Porting a Skyrim mod: [`porting-skyrim-mods.md`](arch-docs/enderal/porting-skyrim-mods.md); what loads and what doesn't: [`install-and-engine.md`](arch-docs/enderal/install-and-engine.md); DLLs and menus: [`skse-and-scaleform.md`](arch-docs/enderal/skse-and-scaleform.md) |
| **[`arch-docs/workspace/`](arch-docs/workspace/)** | **How this repo's tools behave** — Spriggit and the reference trees, the Papyrus import order, testing and logs, authoring cells, doors and NPCs in YAML, and the case studies behind guardrails 12 and 13. [Its README](arch-docs/workspace/README.md) indexes them |
| **[`arch-docs/EGO/`](arch-docs/EGO/)** | **How EGO works and how to patch around it** — the community's Enderal gameplay overhaul, 6203 overridden records. Start with [`patching-ego.md`](arch-docs/EGO/patching-ego.md) before any combat/loot/crafting patch |
| **[`arch-docs/Apocalypse/`](arch-docs/Apocalypse/)** | **What a real port broke and how it was found.** [`enderal-gap-audit.md`](arch-docs/Apocalypse/enderal-gap-audit.md) is the worked example of auditing a ported mod against Enderal's stripped `Skyrim.esm`; [`spell-test-matrix.md`](arch-docs/Apocalypse/spell-test-matrix.md) is what a generated per-item test checklist looks like |
| `arch-docs/enderal-record-patterns.md` | Record shapes that build clean and do nothing in-game |

By subject: combat patches start at [`arch-docs/enderal/combat.md`](arch-docs/enderal/combat.md),
visuals at [`visuals-and-world.md`](arch-docs/enderal/visuals-and-world.md), and anything touching
progression, potions or scripts at
[`progression-and-classes.md`](arch-docs/enderal/progression-and-classes.md) /
[`crafting-alchemy-economy.md`](arch-docs/enderal/crafting-alchemy-economy.md) /
[`scripting-and-actorvalues.md`](arch-docs/enderal/scripting-and-actorvalues.md). Three more cover
the content a patch places things *into*:
[`factions.md`](arch-docs/enderal/factions.md) (the 335+96 faction records, and why the lore
factions mostly do not exist as records — plus the German↔English glossary Enderal's EditorIDs
need), [`bestiary.md`](arch-docs/enderal/bestiary.md) (enemy families, the `_NNE_` tier system,
per-actor XP, and the fact that **nothing scales to the player**) and
[`world-and-dungeons.md`](arch-docs/enderal/world-and-dungeons.md) (the 22 real regions, the
abandoned Location/EncounterZone systems, interior-cell conventions, the map-marker dungeon census).

### EGO is the dominant conflict source in Enderal lists

`Enderal SE - Gameplay Overhaul.esp` (v1.93.1.0, author *Ixion XVII*) overrides **6203** records and
adds **974**. **[verified 2026-08-04]** It is in most Enderal load orders, and a patch from this repo
loads **after** it. Four facts that change how you write a patch, all documented in
[`arch-docs/EGO/`](arch-docs/EGO/):

1. **EGO is not `Localized`.** Every string on every record it overrides collapses from a
   multi-language `Values:` list to a single English `Value:`. So `['Name', 'Description',
   'Version2']` is the **null diff** — filter it out — and copying the FS/Skyrim version of a record
   EGO also overrides re-adds the `Values:` block, which is the tell that you copied the wrong source.
2. **`Player 000007:Skyrim.esm` carries 42 EGO perks.** That record *is* EGO's player ruleset.
   Overriding it without forwarding them deletes the mod's combat, economy, alchemy and mana rules
   while everything else still looks installed.
3. **61 records are injected**, not overridden — FormIDs in `Skyrim.esm`'s space that `Skyrim.esm`
   does not define (`ChaurusChitin 03AD57`, `DeflectArrows 058F68`, the Dragon Priest masks, six
   `DeathItem*` lists…). Referencing one means declaring EGO as a master.
4. **EGO rewrites all three blueprint vendor lists** (`_00ETraderCraftingPlansA/B/C`) — the exact
   records a new craftable-weapon patch needs — plus 123 other leveled lists, 99 GMSTs and 18 GMSTs
   it creates outright.

Before touching a record, `grep` its FormKey in
[`arch-docs/EGO/conflict-index.md`](arch-docs/EGO/conflict-index.md); if it is listed, build your
version from **EGO's** YAML file, not the master's.

## How Enderal differs (and what that breaks)

Read [`porting-skyrim-mods.md`](arch-docs/enderal/porting-skyrim-mods.md) before assuming a Skyrim mod "just works". Each entry
there is a verified mechanism, the class of patch it invalidates, and the evidence.

> **Porting a Skyrim mod? Use the `skyrim-to-enderal-porter` subagent first**, before planning or
> authoring anything. It runs the kill-checks in order and decides whether the mod is portable at
> all and whether it needs a *patch* or a *replacement plugin*. **For a spell or magic mod, follow
> it with `enderal-magic-porter`.**

The rules, one line each:

- **Progression is not Skyrim's:** no vanilla perk-tree UI; Enderal's talents are its own. Hang new
  behaviour off Enderal's perks, keywords or combat styles.
- **Lighting is wholly replaced:** a Skyrim ENB or weather mod is a starting point; watch cutscene
  fades.
- **The five magic schools are renamed:** Destruction = Elementalism, Conjuration = Entropy,
  Restoration = Light Magic, **Alteration = Mentalism, Illusion = Psionics**.
- **Keep a ported spell's `HalfCostPerk`**: 14 of Enderal's talents key off it.
- **A ported spell's MANA COST is computed by the engine unless `ManualCostCalc` is set**, and long
  durations make it uncastable. Set the flag and rescale onto Enderal's per-tier band; **310 is the
  whole-game ceiling**. **The flag also stops the engine deriving the CHARGE TIME**: write
  `ChargeTime` (the longest `SpellmakingCastingTime` of its effects) with it, or the spell casts
  instantly. Detail: [`porting-skyrim-mods.md`](arch-docs/enderal/porting-skyrim-mods.md).
- **Enderal taxes healing MAGIC with Arcane Fever**: a taxed heal carries both `11A4B6` and
  `0493DF` (2.1.4.4). Healing potions (`_NNE_Genesungstrank`) cost no Fever.
- **Recipes:** there is no Skyforge; gate on `GetActorValue Smithing` plus a blueprint `MiscItem`,
  never on smithing perks (the player has them all). Smithing displays as "Handicraft".
- **A ported mod's DISTRIBUTION is the most likely thing to be silently dead**: Bethesda's
  leveled lists mostly do not exist here. Check it first.
- **Audit the WHOLE tree, keyed by `<hex>:<master>`**, then write an invariant check per subsystem
  (archers have ammunition, armour covers the race): a missing-reference count says what is dead,
  never what it costs.
- **RENAME a ported mod's un-Enderal creatures; do not withhold them**: Atronach → Elemental,
  Dwemer → Starling, Dremora → Entropic, Xivilai → Sinistran. Ship only what has been tested.
- **Never ship a `NAVI` record built against a different `Skyrim.esm`**; keep only your own entries.
- **A ported mod's BSA can silently overwrite Enderal's own scripts**: intersect its script names
  with Enderal's (every Enairim port so far ships vanilla `dgintimidate*`).
- **A vanilla FormID that survived may be a completely different record**, in what a mod overrides
  (`00003C` is `MQP01Home`, not Tamriel) and in what it references (`0C891B` is a unique weapon,
  not the Amulet of Mara).
- **Distribution:** Enderal teaches spells from `_01E_SpellBook*` Books through four vendor and
  four loot lists; `(Rank N)` names an upgrade chain; vanilla tier globals `PC<School><Tier>` are
  never lowered, so delete `Global:`; weight injected entries; and **write vendor stock into the
  67 empty `<Merchant>_CustomMerchandise` hooks, not the chests**. Reprice onto Enderal's flat
  gold scale (tomes 20–350).

## Useful FormKey constants

These are **engine-hardcoded** FormIDs — Bethesda's own code depends on them, so Enderal's replacement
`Skyrim.esm` keeps them. They are safe to reference.

> **This table is deliberately short.** Because Enderal's `Skyrim.esm` *is* Enderal (see "Masters"
> above), an ordinary-looking vanilla FormID usually resolves to an Enderal record. Do not extend this
> table from Skyrim documentation — look the record up in `reference/base/Skyrim/` and cite the
> EditorID you actually found. Enderal's own worldspace, keyword, bench and talent FormKeys are
> documented in [`arch-docs/enderal/`](arch-docs/enderal/).

| FormKey | Meaning |
|---|---|
| `000014:Skyrim.esm` | PlayerRef |
| `000038:Skyrim.esm` | GameHour global |
| `000039:Skyrim.esm` | GameDaysPassed global |
| `000010:Skyrim.esm` | MapMarker base |
| `000034:Skyrim.esm` | XMarker base |
| `10F63C:Skyrim.esm` | MapMarkerRef LocationRefType (required for discoverability) |
| `013F42:Skyrim.esm` | `RightHand` EquipType |

> Enderal's own worldspace, keywords, crafting benches and talent perks are **not** listed here on
> purpose. Look them up in a serialized copy of `Enderal - Forgotten Stories.esm` with the
> `spriggit-decompile-reference` skill and add the ones you actually use, with the EditorID you
> found them under. A constants table copied out of Skyrim documentation is worse than no table.

## Gotchas

- **Enderal's cell EditorIDs are German; the display names are English.** Riverville is
  **`Flusshaim*`**, Ark is **`CapitalCity*`**, and the Sun Temple is `Suntemple*`. **[verified]**
  Searching `reference/base/*/Cells/` by the English town name returns **nothing** — grep the
  localized `String:` values instead, then read the EditorID off the match. This is also what a `coc`
  command needs: `coc FlusshaimShopSura` lands in "Riverville, Sura's Sharp Steel".
  - **This applies to NPCs too, and it will put the wrong name in your mod page and your docs.**
    **[verified 2026-08-26]** `_00E_FS_Wildmage_*` display as **"Shrouded Mage"** — all three of
    them, and they are the only three NPCs in the game that do. `_00E_UndercityHehler02` is
    **"Fence"** (*Hehler* = fence). Triumvirate's vendor docs called them "Wild Mage" and "Hehler"
    for a whole release because the EditorID was never checked against the `Name` block. When you
    name an NPC anywhere a player will read it, grep the record's English `String:` first.
- **Cells, refs, doors, rooms and NPCs in the YAML**: the full notes are in [`cell-and-npc-authoring.md`](arch-docs/workspace/cell-and-npc-authoring.md). The rules:
  - Placed refs live inside the cell's single `RecordData.yaml`. To add one object to a cell, copy
    the **winning** cell record, delete its `NavigationMeshes:` block and list only your new ref.
  - A new NPC in a plugin that ships no assets: a **Traits template** on an existing NPC gives it
    a face (and makes it look identical to the template).
  - **Wiring a new load door (door pairs):** a door's `TeleportDestination` is where the player
    arrives, in front of the **partner** door. Derive it from the partner's placement.
  - The Sun Temple's fake doors cover **real holes**; do not disable them.
    `SuntempleTreasurecamber 14DB0F` is a furnished room nothing links to. An owned new interior
    needs the `PublicArea` flag, or walking in is trespassing.
- **Never `setstage` a main quest the save has not reached, not even to test a condition.**
  **[verified in game 2026-12-19]** On a quest that is not running, `setstage` starts it first,
  and starting runs its `StartUpStage`. MQ06's stage 1 calls `_00E_MQ06_Functions.SetUp()`, which
  moves the player into the High One vision, holds `FadeToBlackHoldIMOD` (a black screen), takes
  the whole inventory into an MQ05 container and starts the vision scenes. The console cannot
  undo it; reload. To test content gated on a main-quest stage, give the condition a test switch
  instead: Sunfire's Light ORs `GetStage MQ06 >= 52` with the Global `_SFL_DebugOrderMember == 1`
  (and the pre-induction brush-off ANDs `== 0`), so `set _SFL_DebugOrderMember to 1` stands in
  for the induction on any save. In a condition list the `OR` flag joins a condition to the
  **next** one, so the pair sits as one group between the ANDed conditions around it.
- **A light plugin's in-game FormIDs are `FE` + its light index (3 hex digits) + its own 3.**
  On Basenderal, the first light plugin of ours is **`FE004`** (after the four light plugins in `Skyrim.ccc`), so
  `000D01` is `FE004D01`. Read the index off a Crash Logger dump (`[FE:  4]`) rather than from
  MO2's `loadorder.txt`, whose order does not match the engine's.
- **Rotation order:** a placed ref's rotation is `R = Rx(-rx) * Ry(-ry) * Rz(-rz)` (X outermost,
  angles clockwise). Mirroring a room reflects each ref's full rotation; drop and rebuild its
  navmesh and lock its fake doors. Dressing a room: transplant SureAI's own clusters (shelves back
  onto local +y; a crafting bench's origin is where its user stands). A navmesh can be written
  straight into the YAML with `tools/navmesh-gen/`. All in [`cell-and-npc-authoring.md`](arch-docs/workspace/cell-and-npc-authoring.md).
- **PowerShell variable names are case-insensitive: `$npc` and `$NPC` are the same variable.**
  (It bit four more times on 2026-12-01: `$p`/`$P`, `$t`/`$T`, `$ws`/`$WS`, `$door`/`$DOOR`.)
  **[verified 2026-11-30]** A generator that held the record text in `$npc` and its FormKey in
  `$NPC` wrote the whole record into its own `FormKey:` line. `-replace` and `-match` are
  case-insensitive too, so a scripted rename that tells them apart by case undoes itself. Name
  the two differently (`$npc` / `$fkNpc`). And a replace helper that escapes `$` in its
  replacement text silently disables `$1` backreferences.
- **Placing a ref in an EXTERIOR cell** needs the WRLD record (cut before `TopCell:`) and the
  block and sub-block `GroupRecordData.yaml` beside the cell, or Spriggit silently builds a plugin
  with no `WRLD`/`CELL`/`REFR` at all. Layout in [`cell-and-npc-authoring.md`](arch-docs/workspace/cell-and-npc-authoring.md).
- **Never rewrite a UTF-8 doc with PowerShell 5.1's `Set-Content -Encoding utf8`.** **[verified
  2026-08-03]** It reads the file as the system ANSI codepage and writes it back as UTF-8 **with a
  BOM**, double-encoding every non-ASCII character — every `—` in this file became `â€"` in one
  pass, and `git diff` then reports the whole file as changed. It happened here while resolving a
  rebase conflict in `CLAUDE.md`. Use the Edit tool for surgical text changes, or `git checkout` the
  file and redo them; if you must script it, read and write with an explicit
  `[System.Text.UTF8Encoding]::new($false)` rather than the `-Encoding utf8` shorthand.
- **`E - Update.bsa` loads last and wins.** When a record or asset doesn't look like the one you
  found in `E - Meshes.bsa`, check `E - Update.bsa` before concluding your patch is wrong.
- **Don't give a patch you author a DLC master** — there is nothing in the stubs to reference. But
  the stubs *do* load (see "Masters" above), so a third-party plugin that masters one is fine and
  needs no user action. What you get is *loading*, not *working*: every FormID into a stub resolves
  to null, because the stubs hold 1–2 records between them. `Dragonborn.esm`'s single record is
  `DLC2MiraakRace` `03CA97`. **[verified]** Adding the DLC to your own master list does **not** help a
  dependent patch either — tested directly, it changes nothing. **[verified]**
  - A patch may override each record carrying a DLC reference and repoint or drop it, but weigh that
    against doing nothing: a dangling FormID is **proven harmless** here (Apocalypse ships 67 recipes
    and 144 scrolls full of them and the game runs), whereas a *null* is not automatically better.
    **Null `BNAM` on a `COBJ` has zero precedent in Enderal** — all 1,859 of its recipes carry a real
    bench keyword, none null, none absent. **[verified]** We shipped 67 null ones on the reasoning
    that null "is a real engine sentinel"; that reasoning was never tested and the overrides were
    later dropped entirely. If a dangling reference already makes the record unreachable, **leave it
    alone** — that is the proven archetype (guardrail 3), and an override that achieves nothing is
    still a record you have to be right about.
- **Form-version ceiling, BEES, reading a DLL's exports, bisecting a load crash:** in
  [`install-and-engine.md`](arch-docs/enderal/install-and-engine.md). In short: read a ported plugin's `HEDR` (the float at file
  offset 30) before planning; and when a patch crashes the game at load, run the cheap controls
  first (an empty plugin under the same name, then masters only, then bisect the masters) before
  suspecting any record.
- **Compiling against vanilla signatures.** If a script compiles clean and then misbehaves on an
  Enderal type, check the `-i` order — Enderal's tree must be first. 448 names collide (2.1.4.4).
- **FOMOD images that actually render in MO2** — a config can build clean, pass
  `build.ps1 -CheckFomod`, open its wizard normally, and still show *no image at all*. Nothing
  warns you. This recipe is confirmed working in MO2; copy its shape rather than re-deriving:
  1. `path=` is relative to the **archive root**, so an image at `fomod/images/foo.jpg` is
     referenced as `path="fomod\images\foo.jpg"` — *including* the `fomod` prefix.
  2. Use **backslashes** in `path=`.
  3. Declare an `<installSteps>` block, even for a patch with no real choices (one
     `SelectExactlyOne` group holding a single `Recommended` plugin). A config with only
     `<requiredInstallFiles>` gives MO2 no wizard page to draw the banner on.
  4. Use a **baseline** JPEG or a PNG, not a progressive JPEG. Check with
     `od -A d -t x1 -v img.jpg | grep -oE 'ff c[0-9a-f]'`: `ff c0` is baseline (fine), `ff c2` is
     progressive. Re-encode progressive files via `System.Drawing` before shipping.

  These four were fixed **together** after several one-at-a-time attempts each failed, so which is
  individually decisive is unverified — treat the set as the known-good recipe, and do not drop one
  on the assumption it does not matter.

  `build/build.ps1 -CheckFomod` enforces points 1, 2 and 4: an unresolvable `path=` or a
  progressive JPEG **fails** the check (with a "did you mean `fomod\…`?" hint for the missing
  prefix), and forward slashes warn. It cannot check point 3 — whether an `<installSteps>` block
  exists at all — because a config legitimately may not want one.
- **Enderal's Scrolls carry no `MenuDisplayObject`** — 0 of its 34 (32 in `Skyrim.esm`, 2 in FS).
  **[verified 2026-08-07]** A ported mod's scrolls usually do, pointing at a vanilla static Enderal
  dropped (Apocalypse's 144 all named `076E8F:Skyrim.esm`). **Delete the field rather than picking a
  substitute** — matching the host's archetype beats inventing one (guardrail 3).
- **Decompiled `.psc` is a reconstruction** (Champollion): auto-named vars, reconstructed control
  flow, lost comments/flags. Enderal ships real source for its own scripts in `ScriptsEnderal.zip` —
  **read that instead of decompiling** whenever the script is Enderal's. Invocation is
  `Champollion.exe -p <outdir> <input.pex>` — `-p` is the output **directory** and the input comes
  last. Any other arrangement just prints the usage banner.
- **Missing-type compile errors** → the referenced API's source isn't on the import path; add its
  `Source\Scripts` dir to `importDirs` in `tools.json` and record it in the imports table above.
- **Emptying a collection in the YAML means DELETING its key, not leaving it bare.** **[verified
  2026-08-05]** Spriggit omits a collection key entirely when the collection is empty — a FormList
  with no entries serializes to just `FormKey:` + `EditorID:`, with no `Items:` line. Remove the
  last entry and leave `Items:` behind, and deserialize dies with
  `Expected 'SequenceStart', got 'Scalar'`. The build fails loudly, so this one is cheap.

  The related trap is **not** cheap: when scripting that key removal, remember a YAML block sequence
  sits at the **same indentation** as the key that owns it —

  ```yaml
  Flags:
  - IgnoreResistance
  ```

  so an "is anything indented under this key?" test deletes live keys (`Flags:`, `Effects:`,
  `Conditions:`) across the whole tree. A key is empty only when the next non-blank line is neither
  more indented **nor** a `- ` item at the same indent. This corrupted several records here before
  it was caught; the fix is in `src/BiggieTraits/tools/00-common.ps1`.
- **`build/manifest.json` supports an `assets` array** for releases that ship more than a plugin and
  its `.pex` — `Interface/`, `MCM/`, `SKSE/`, KID/SPID `.ini`. Entries are `{from, to}`, both
  repo-relative; `to` is the path inside the archive (`""` = root). For a **folder** source the
  folder's *contents* are copied into `to`, so `to` names the destination exactly — that is what lets
  `src/<Mod>/Scripts/source` land at `Source/Scripts`.
- **YAML comments do not survive a re-serialize.** Spriggit rewrites the folder from the binary
  plugin, so any `#` comment you add to a record file is lost the next time anyone runs
  `/spriggit-serialize`. Put durable explanation in this file or `arch-docs/`, not in the record YAML.
- Edit `.psc`/YAML, never the binary `.pex`/`.esp`. Commit source, not build artifacts.
- See `arch-docs/enderal-record-patterns.md` for the in-game failure modes that produce no build
  error — that list is the single highest-value read before authoring a new patch.
