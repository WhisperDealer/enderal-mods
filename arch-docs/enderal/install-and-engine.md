# Enderal's install, masters and engine: what loads and what doesn't

> Moved out of [`CLAUDE.md`](../../CLAUDE.md) on 2026-12-20 to keep that file short; the text is
> unchanged. "Above", "below" and "guardrail N" refer to `CLAUDE.md`, which keeps a
> one-line summary of each rule here.

Everything in this section was read off the installed game, not recalled. Re-verify with the same
commands if the install moves or updates.

**Install** — Enderal SE is a *separate Steam app* with its own copy of the engine; it is not a mod
folder inside Skyrim SE. On this machine:
`C:/Gaming/steamapps/common/Enderal Special Edition` (version **2.0.12.4**; **2.1.4.4** since 2026-10-27). **[verified]**

> **2.1.4.4:** the folder now ships `skse64_1_7_104.dll` and `SkyrimSE.exe` **1.7.104.0**. The rest of this paragraph describes 2.0.12.4.

**Engine / SKSE version.** The game folder ships `skse64_1_5_97.dll` — Enderal SE is pinned to
**SSE 1.5.97**, not 1.6.x. **[verified]** Every SKSE plugin (`.dll`) in the list must be a **1.5.97
(“Special Edition”, pre-AE)** build. A 1.6.640/AE build loads nothing and usually takes SKSE down
with it. This is the single most common source of "the list doesn't launch" reports.

**Masters.** `Enderal - Forgotten Stories.esm` declares exactly **two** masters — `Skyrim.esm` and
`Update.esm`. **[verified]** (Read from the TES4 header: two `MAST` subrecords, then `ONAM`. Author
`Niseam`, HEDR version 1.7, flags `0x81` = ESM + Localized.)

> **Do not master the DLC — they are empty stubs.** `Dawnguard.esm`, `HearthFires.esm` and
> `Dragonborn.esm` sit in Enderal's `Data/`, but they are **not** in `plugins.txt`, **not** mastered
> by Enderal, and **not the real DLC**: they are 44 KB, 80 bytes and 44 KB respectively, and
> serializing them yields **1–2 records each**. **[verified]** `HearthFires.esm` at 80 bytes is a
> bare TES4 header with no content at all. Enderal ships them only so the SSE engine finds the
> filenames it expects.
>
> Mutagen's *implicit* base-master list for `EnderalSE` does include them **[upstream]**, so Spriggit
> will not object if you add one. There is nothing in them to reference anyway, so don't. Compare
> `reference/base/Dawnguard-stub/` with `reference/base/EnderalFS/` if you ever doubt it.
>
> **But the engine DOES load all three stubs, always, whether or not `plugins.txt` lists them.**
> **[verified 2026-08-02]** — read straight out of a running game's plugin table via a Crash Logger
> dump on a profile that never enabled them:
>
> ```
> PLUGINS: Light: 13  Regular: 31  Total: 44
>   [ 0] Skyrim.esm   [ 1] Dawnguard.esm   [ 2] HearthFires.esm
>   [ 3] Dragonborn.esm   [ 4] Update.esm   [ 5] Enderal - Forgotten Stories.esm
> ```
>
> Corroborated independently by the plugin array inside a `.ess` save. So the older claim here — that
> a plugin mastering a DLC "fails to load" and that users must tick the stub — was **wrong**, and it
> shipped in a patch's FOMOD before anyone tested it. A third-party mod that masters `Dragonborn.esm`
> loads in Enderal with no user action at all; its references into the stub simply resolve to nothing.
> Note also that the engine's real order puts the DLC **before** `Update.esm`, which is not the order
> `loadorder.txt` shows.

> **2.1.4.4:** `plugins.txt` is now empty. The stock list is `Skyrim.ccc` in the game root: four header-only Creation Club plugins, `_ResourcePack.esl`, then FS and SkyUI. The Dawnguard and Dragonborn stubs now hold 3 and 2 records.

**Stock load order** (`%LOCALAPPDATA%\Enderal Special Edition\plugins.txt`) **[verified]**:

```
*Enderal - Forgotten Stories.esm
*SkyUI_SE.esp
```

SkyUI is **built into Enderal**, not an add-on. Do not let the list install a second copy.

**Archives.** Enderal's own content is in `E - *.bsa`; voices in `L - Voices.bsa`; the vanilla
`Skyrim - *.bsa` are also present. **[verified]**

| Archive | Holds |
|---|---|
| `E - Meshes.bsa`, `E - Textures1.bsa`, `E - Textures2.bsa` | Enderal meshes/textures |
| `E - Misc.bsa` | interface, **scripts** and misc |
| `E - Sounds.bsa`, `L - Voices.bsa` | audio, voiced dialogue |
| `E - Update.bsa` | later-patch overrides — **loads last, so it wins** |
| `Skyrim - *.bsa` | untouched vanilla assets Enderal still uses |

**No Creation Kit and no Papyrus compiler ship with Enderal.** **[verified]** Both come from an
ordinary Skyrim SE install (`skyrimSeRoot` in `tools.json`). They are the correct tools — Enderal SE
*is* SSE — you just point them at Enderal's `Data`.

> ### THE FORM-VERSION CEILING: Enderal will not load a plugin whose `HEDR` version is 1.71
>
> **2.1.4.4: describes the 1.5.97 engine.** On 1.7.104 the ceiling is very probably lifted. Prove it once in game (enable a 1.71 plugin, `help <record> 4`) before shipping anything that depends on it.
>
> **[verified in-game 2026-08-02. Read this before porting any Skyrim mod.]**
>
> Enderal SE runs SSE **1.5.97**, and that engine **silently refuses any plugin written at `HEDR`
> form version 1.71**. No warning, no log entry, no missing-master dialog — the plugin is simply
> absent from the game. `HEDR` 1.70 is the ceiling; 1.71 is what the 1.6/AE-era Creation Kit and
> newer tools emit.
>
> **Proof:** `Apocalypse - Magic of Skyrim.esp` is 1.71. With it enabled, `help wither 4` in the
> console finds nothing, though the mod defines a spell whose EditorID and name both contain
> "Wither". Change **four bytes** — the `HEDR` version float at file offset 30 — from 1.71 to 1.70,
> leave every other byte identical, and the spell appears. Single variable, both directions.
>
> **How this presents, and why it is so hard to spot:**
>
> - The mod appears installed and enabled. MO2 is happy. The game launches.
> - Nothing it adds exists. `help <anything> 4` finds none of its records.
> - **A patch that masters it crashes the game**, because the patch loads, tries to bind to a master
>   the engine skipped, and dereferences null during data load:
>   ```
>   EXCEPTION_ACCESS_VIOLATION  SkyrimSE.exe+05E1F22   mov rdx, [rax+0x158]   rax = 0
>   PROBABLE CALL STACK: ... InitTESThread
>   PLUGINS: Light: 0  Regular: 0  Total: 0      <-- data handler never finished
>   ```
> - Setting the *patch* to 1.71 makes the crash disappear — because the patch is now skipped too.
>   **That is a false fix and it was shipped once.** A crash that vanishes because both plugins
>   became invisible looks exactly like a crash that was fixed.
>
> **Check `HEDR` before you plan anything.** Read the float at offset 30 of the `.esp`
> (`src/Apocalypse/tools/verify-plugin-structure.ps1` prints it). If it is 1.71:
>
> - a patch plugin **cannot** work — the only route is to rebuild the mod's own plugin at 1.70,
>   which means shipping a modified copy under the same filename (keeps its BSAs loading). Check the
>   author's permissions first.
> - when authoring with Spriggit, set `ModHeader.Stats.Version: 1.7` **explicitly**. Mutagen's
>   default is **1.71**, so a plugin that never mentions the field builds itself invisible.
>
> **This is not rare.** Five other plugins in the `thepath` modlist are 1.71 and therefore inert:
> `CS Light.esp`, `DynDOLOD.esp`, `Enderal Weather - HDR.esp`, `standard_lighting_templates.esp`,
> `TerrainHelper.esp` — most of a visuals layer, loading nothing, with no error anywhere. Audit any
> Enderal list for this.
>
> **Check the mod's DEPENDENCIES for 1.71 too, not just the mod.** **[verified 2026-08-05]** Porting
> Biggie Traits turned up `Biggie Traits.esp` at 1.71 *and* `b612.esp` — the UI library that supplies
> its trait-selection menu — also at 1.71. Rebuilding only the mod would have produced a plugin that
> loads and a menu that never opens, which reads like a scripting bug and is not one. Any required
> mod that ships an `.esp` is subject to the same ceiling, so run the offset-30 check over the whole
> dependency chain before concluding a port is one plugin's worth of work.
>
> ### BEES LIFTS THE CEILING — check for it before rebuilding anything
>
> **2.1.4.4: moot.** BEES backports 1.71 support to 1.5.97, and Enderal no longer runs 1.5.97.
>
> **[verified in-game 2026-08-05 — this corrects the section above, which describes the STOCK
> engine.]** **Backported Extended ESL Support (BEES)** by Nukem
> (`BackportedESLSupport.dll`, Nexus 106441) makes 1.5.97 load 1.71 plugins. Its export table
> carries `SKSEPlugin_Query`, so it loads on Enderal, and the mechanism is visible in the binary:
>
> ```
> LoaderHooks::ReadFormVersionHook::Thunk(RE::TESFile*, void*, unsigned int)
> ```
>
> — it hooks the form-version read itself. It also resolves the address library through
> `version-{}.bin`, which is the name Enderal ships.
>
> Proven by direct A/B in `thepath`: with BEES enabled, the **stock** `b612.esp` (1.71) loads and
> Biggie Traits' trait menu works; with BEES disabled and the same stock plugin, the menu cannot be
> used at all. That second half is `b612.psc` doing
> `Game.GetFormFromFile(0x800, "b612.esp")` — when the engine skips the plugin the lookup returns
> `None` and every B612 menu silently fails.
>
> **So the first question about a 1.71 mod is no longer "how do we rebuild it" but "is BEES in this
> list?"** With BEES, a 1.71 dependency needs no conversion at all — which is why this repo ships
> **no** B612 conversion despite having written one. Rebuilding a third-party plugin carries a
> permissions burden and an update burden forever; requiring BEES carries neither.
>
> Two things this does **not** change:
>
> - **Author your own plugins at 1.70 regardless.** It costs nothing and keeps them working in lists
>   without BEES. `Biggie Traits.esp` here is 1.70 for exactly that reason, so only its *dependency*
>   needs BEES.
> - **A conversion is still worth it when the mod's CONTENT is wrong for Enderal.** BEES would have
>   let stock Biggie Traits load, and it would still have overridden five nonexistent Skyrim house
>   cells and offered 14 traits with no target. Form version is one reason to rebuild, not the only
>   one.
>
> Worth revisiting: `Apocalypse` is a **replacement plugin** partly because of this ceiling. With
> BEES it could in principle have been a patch. Its other changes (renames, distribution rebuild)
> are extensive enough that this was probably still the right call — but the reasoning recorded in
> `src/Apocalypse/tools/README.md` now overstates the case.

> ### Proving an SKSE plugin is 1.5.97-capable WITHOUT launching the game
>
> **2.1.4.4: the target is now 1.7.104.** A `Query`-only DLL will **not** load. A DLL needs `SKSEPlugin_Version` and a 1.7.104 address-library build; SKSE 2.3.1's changelog says 1.7.x plugins must be rebuilt for the address-library change. The table below is the 1.5.97 reading.
>
> **[verified 2026-08-05]** SE-era SKSE (1.5.97) calls a DLL's **`SKSEPlugin_Query`** export. The
> AE-era entry point is **`SKSEPlugin_Version`**. So reading the PE export table decides
> SE compatibility statically:
>
> | Exports | Means |
> |---|---|
> | `Query` only | SE-only build — fine for Enderal |
> | `Query` **and** `Version` | CommonLibSSE-NG build — runtime-agnostic, fine for Enderal |
> | `Version` only | **AE-only — will not load on 1.5.97** |
>
> Validated against Keyword Item Distributor's own FOMOD, which ships `SE/` and `AE/` folders: the
> `SE/` DLL exports `Query`, the `AE/` DLL exports only `Version`. This turns "is this whole SKSE
> stack usable?" from a build-deploy-launch cycle into a minute of reading headers. Note it proves
> the *entry point* matches, not that the plugin behaves — still launch before claiming it works.
>
> Two related facts from the same session: CommonLibSSE-NG DLLs look for the address library under
> **both** `Data/SKSE/Plugins/versionlib-{}.bin` and `version-{}.bin`, so Enderal's stock
> `version-1-5-97-0.bin` satisfies them with no rename. And a dependency's **Papyrus** side needs
> checking separately — po3's Papyrus Extender ships different script signatures per era, so confirm
> the functions a ported script imports exist in the SE build's `.psc`.

> ### Debugging a load crash: bisect the PLUGIN, not the records
>
> **[verified — learned the expensive way on the Apocalypse patch.]** When a patch crashes the game
> at load, the instinct is to suspect the records. Six record-level hypotheses were tested and all
> six were wrong, because the cause was in the 24-byte header. **Run the cheap controls first, in
> this order** — each is one launch and each halves the search space:
>
> 1. **Empty plugin.** Hand-write a valid TES4 with no masters and no records under the same
>    filename. If that crashes, nothing you authored is involved.
> 2. **Masters only, no records.** Add the real master list, still zero records. This separates
>    "header/masters" from "content" in one launch.
> 3. **Bisect the master list**, then the header fields (`HEDR` version, flags), then records.
>
> `scratchpad/make-masters.ps1`-style hand-built plugins are better than toolchain output here
> precisely because they remove the toolchain as a variable. Also: **isolate one variable per
> launch** — an early run changed the ESL flag and the record set together and proved nothing.
