# SKSE plugins and Scaleform menus (learned on Quest Journal Overhaul, 2026-12-20)

> Moved out of [`CLAUDE.md`](../../CLAUDE.md) on 2026-12-20 to keep that file short; the text is
> unchanged. "Above", "below" and "guardrail N" refer to `CLAUDE.md`, which keeps a
> one-line summary of each rule here.

**[verified in game 2026-12-20]** unless marked.

- **A 1.5/1.6-era SKSE DLL fails on Enderal 2.1.4.4.** SKSE 2.3.1 says *"must be recompiled for new
  address library"* and skips it. Rebuild it on **CommonLibSSE-GG** (eddoursul's MIT fork with native
  1.7.99/1.7.104 support), copying the build of **EnderalSE.dll itself**: SureAI ship its source as
  `Data/SKSE/Plugins/fs_src.zip` (CMake + FetchContent at a pinned commit, no vcpkg, static CRT).
  `src/QuestJournalOverhaul/cpp/` is that pattern with nlohmann-json added. Build with `cpp/build.cmd`
  (VS 2026 + CMake are installed); the first configure fetches everything and takes a few minutes.
- **Build with `ENABLE_SKYRIM_VR ON`, as EnderalSE.dll does.** With it OFF, this CommonLibSSE-GG calls
  `Actor`'s and `TESObjectREFR`'s virtual functions past slot 0x90 by position in the header, and the
  header has one entry too many: `IsDead()` and `IsInFaction()` ran their neighbours and answered
  *true for every actor* (Bestiary, seen in the log 2027-01-01). Nothing warns or crashes. With VR ON
  each call looks up its slot for the running game. Distrust a flat build whose test "always passes".
- **Read `fs_src.zip` before writing a hook.** EnderalSE.dll already patches the journal: its
  `StayAtSystemPage` is the same `JournalMenu` vfunc 0x1/0x4 hook that "Stay at System Page NG"-style
  mods (QJO included) carry, so drop theirs. Its `DialogueMenuPatch::OpenJournal` records
  `REL::VariantID(52428, 53327, 0x92F0F0)` as checked through 1.7.104 — QJO's "open the map" call is
  the same function.
- **A committed DLL can go stale, like a `.pex`.** `cpp/build.cmd` runs
  `tools/04-dll-provenance.py --record`, which ties the DLL's SHA-256 to a hash of `cpp/src`, the
  CMake files and presets; run it without `--record` before committing to prove the DLL is current.
- **Never put C++ source in a folder named `skse/` next to an `SKSE/` release folder.** Windows paths
  are case-insensitive, so they are ONE folder: the release asset `SKSE` swallowed the whole CMake
  build tree and the archive came out at **760 MB** instead of 767 KB. Check the archive listing.
- **Enderal ships its own loose `interface/quest_journal.swf`: SkyUI 6.11 SE** with two real changes
  (`SystemPage`: Save reordered, no "Installed Content"). A mod's `quest_journal.swf` built on an older
  SkyUI reverts that, so **port the mod's script edits into Enderal's movie** rather than shipping its
  copy. Basenderal also enables a separate SkyUI mod whose `quest_journal.swf` overrides Enderal's —
  the CLAUDE.md rule against a second SkyUI, seen in practice.
- **Editing Scaleform without Flash: JPEXS FFDec** (`$Tools.ffdec`, `C:/Tools/ffdec/ffdec-cli.jar`,
  Java 8 is enough). `java -jar ffdec-cli.jar -export script <dir> <swf>` decompiles the AS2;
  `-importScript <in.swf> <out.swf> <scriptsdir>` recompiles only the files present in `scriptsdir`
  (same `scripts/__Packages/...` layout) and keeps `CWS` compression. `tools/swfpatch.py` wraps it:
  anchored edits that must match once, a SHA-256 pin on the source SWF, and a re-export proving that
  **only** the intended scripts changed. Two traps:
  - a bare `var x;` class member emits no AS2 bytecode, so the decompiler invents those lines from
    usage and they shift after a rebuild (`OptionStepper` gained six) — compare with them removed;
  - QJO's `onTabClick` decompiled truncated. Read a decompile as evidence of intent, then write the
    edit against the target movie's own text.
  `-format sprite:png -export sprite` renders a sprite's frames, which is how to find which knotwork
  frame is which.
- **Quest TYPE drives anything a menu keys on, and Enderal reuses the vanilla types for its own
  content:** DarkBrotherhood = Calia (`CQC*`) and Rhalâta (`FS_NQR*`), CompanionQuests = Jespar
  (`CQJ*`), ThievesGuild = the guild (`NQ_G_*`), CivilWar = bounties (`NQ_Bounty*`). So a Skyrim UI mod
  shows the DB skull, Companions wolf and Imperial dragon on them. QJO's JSON `"type"` override
  redraws the knotwork only, leaving the category alone: the DLL sets it in `RequestQuestLocation`
  on the menu's copy of the **selected** quest, after the list is already sorted.
- **Enderal never redrew the Skyrim quest emblems.** Its own `quest_journal.swf` carries the vanilla
  knotwork sprite unchanged (sprite 492, 11 frames: dragon, eye, key, skull, wolf, ...). So there is
  nothing of SureAI's to copy, and new art means generating it, tracing it to SVG and importing it
  as a shape: a bitmap blurs, because the same frame is drawn large as the faded background. QJO's
  `knotwork_endpieces.swf` has 16 labelled frames, and a numeric string (`"13"`) selects by number:

  | # | Label | Emblem | # | Label | Emblem |
  |---|---|---|---|---|---|
  | 1 | Main | dragon | 9 | CivilWarImperial | Imperial dragon |
  | 2 | MagesGuild | eye | 10 | DLC01Vampires | moon and stars, **with a vampire face** |
  | 3 | ThievesGuild | key | 11 | DLC02 | flowing wave |
  | 4 | DarkBrotherhood | skull | 12 | CivilWarSons | bear |
  | 5 | Companion | wolf | 13 | DLC01Dawnguard | sun / compass rose |
  | 6 | Favor | scrollwork | 14, 15 | Completed, Failed | |
  | 7 | Daedric | Oblivion sigil | 16 | Factions | plain shield |
  | 8 | Misc | plain endpiece | | | |

  The QJO conversion uses one per section, on the header and on every quest in it (user's choice
  2026-12-20): Main = sun (13), Companions = skull (4; every companion comes back from death),
  Guilds = shield (16), Side = plain (8), Bounties = eye (2). On 2026-12-21 `tools/06` added new
  vector frames after the 16: `GoldenSickle` (17) and `Rhalata` (18) on those factions' quests
  (reworked the same day to put their emblems where the Holy Order eye sits, about five bracket
  heights from the right edge, the measure the headers and the main and side pieces are held to; on
  2026-12-22 the five quest-only pieces, 17, 18, 20, 21 and 25, became compact like Skyrim's Companions and
  Daedric ones: a larger emblem bound by the cords, its centre 3.68 bracket heights from the right edge)
  (headers keep the section emblem), `HolyOrder` (19), which replaced the sun on the Main header
  and every main quest, and `Calia` (20, her face mark) and `Jespar` (21, two iron daggers) on
  their companion quests (the Companions header keeps the skull), then `Enderal` (22, the Enderal
  logo), which replaced the plain piece on the Side header and every side quest, and `EnderalMisc`
  (23, an open book with its pages blowing away; the logo cut off through the orb until 2026-12-22) on the four collection quests and on the Misc Objectives
  screen (X), whose `header` and faded `backgroundKnot` drew the stock `Favor` scrollwork, and
  `Guilds` (24, a hanging swallowtail banner bearing a ring and dot), which replaced the shield on
  the Guilds header; no quest drew the shield, since every guild quest has its questline's piece;
  and `Bounty` (25, a coin purse stabbed through by a dagger), which replaced the eye on the
  Bounties header and the three bounty quests (since 2026-12-22 there is no Bounties section: the
  bounty quests sit in Side Quests and keep the purse), then `Hourglass` (26) and `HourglassBroken` (27, the
  same hourglass shattered, generated as an edit of it) on the Completed and Failed headers, which
  drew the stock 14 and 15 (a tick and a cross), and `Fellowship` (28, two ravens face to face
  around a heart; clasped forearms until 2026-12-22; since 2026-12-29 its right wing, like the
  Guilds ribbon, grows out of knotwork at the bracket), which replaced the skull on the Companions header (no companion quest drew it), and `DustPit` (29,
  2026-12-23, the barred gate of the Dust Pit) on Blood and Dust (`FS_NQR01`) alone, which only names the
  Rhalâta at its end. `HolyOrderQuest` (30) and `EnderalQuest` (31), 2026-12-23, are compact versions of the
  main and side emblems for the quests themselves; the wide 19 and 22 are on the headers only.
  **`backgroundKnot` is not the
  shared endpiece sprite**: it places QJO's private copy (sprite 272, stock frames only), so a new label
  missed and the clip played through every frame, flickering. 02 re-points it at the imported sprite 50
  (`character_swaps` in `swfpatch`); check which sprite a clip is before sending it to a new label. A piece whose bracket is
  small beside its emblem is drawn at a `scale` below 1 (the side piece at 0.8), its bracket centred
  on the stock one, rather than crushing its tail to fit.
- **A new quest of ours needs three things to look right in QJO and beside the compass** (worked in game, 2026-12-28 and 2026-12-31).
  Difficulty: end the FIRST objective's text (and the fights') in SureAI's `(*)` to `(****)`; with no mark the
  banner is a blank shield. Knotwork: ship `interface/quests/<plugin name>.json` in the quest's own mod,
  `{"<plugin>.esp": {"<quest EditorID>": {"category": "side", "type": "EnderalQuest"}}}`: the DLL reads every
  `.json` in that folder, and a quest none of them lists draws the stock Skyrim piece of its type.
  Knotwork again, for the compass's quest list and for journals without QJO, which cannot read that JSON: ship
  `SKSE/Plugins/Knotwork/<mod name>.ini`, `[<plugin>.esp]` then `0x<FormID> = 38` (the Enderal logo). The INIs add up, and
  without `Knotwork.dll` the file does nothing. IDs from 37 are ours: with Knotwork but none of our knotwork files, 38 is an empty banner.
- **The stock journal can tell quests apart without a DLL.** Every `TitleList` entry the engine hands
  `quest_journal.swf` carries the quest's `formID` as a number, so a script edit in
  `QuestsPage.onQuestHighlight()` can choose per quest (`src/EnderalKnotworks/`, worked in
  game 2026-12-22). `Skyrim.esm` quests match on the whole ID; Forgotten Stories' on the low six
  digits, since its load index is not fixed. Its endpiece sprite (492) draws the left AND right end in
  each frame, 2348 twips either side of centre, at the same scale as QJO's left-only pieces.
  **Vel'dun UI Enderal's** journal (sprite 182) left-aligns the title and has the left end only, in
  `#D1C7AE`, about 2600 twips of room before it. FFDec's XML round trip rewrites bit WIDTHS (`nbits`,
  `numFillBits`) in an embedded font: compare values, not `tostring()`.
- **Jelidity's Knotwork (Nexus SSE 128235) picks a knotwork per quest from an INI.** Read from its source and files,
  2026-12-23; the Vel'dun patch built on it worked in game the same day. `Knotwork.dll` (2.1.2 is a 1.7.99/1.7.104 build, AGPL source at
  SeaSparrowOG/Knotwork) reads `SKSE/Plugins/Knotwork/*.ini` at kDataLoaded, `[plugin]` then `0xFormID = ID`, and
  writes the ID over the quest's **type**; every quest of type None becomes 8 (side quest). A journal patched for
  it imports `jelidity/knotwork.swf` (sprite `Knotwork`, 61 frames labelled by ID; 37-61 are one placeholder,
  57-61 taken by its QJO patch). Traps: INIs apply in byte order, last wins, and `_` sorts after capitals, so a
  name must start in lower case to beat `_Knotwork.ini`; a comment after a value makes it read as 0; QJO's DLL
  gives types above 11 no section. Enderal's stock journal does not import the movie, and Knotwork's own journal
  is SkyUI's, not Enderal's. `src/EnderalKnotworks/tools/02` builds the Vel'dun patch this way,
  and `03` a `knotwork.swf` with none of Jelidity's art (their page asks before generative AI is used on their files).
- **QJO's page can take its piece from Knotwork too** (worked in game 2026-12-31, both looks; `tools/questpage.py`). The
  journal entry's `type` is Knotwork's ID, and the ID is the frame number, so the page places `jelidity/knotwork.swf`
  beside its own endpieces and shows one of the two. Three things follow. The type no longer says which section a quest
  belongs to, so `enderal.json` gives every quest a `category`. QJO's DLL writes a JSON `"type"` over the ID, so that
  version's `enderal.json` has none, and the page keeps the ID from `SetQuests` (`qjoKnot`). Jelidity's pieces draw
  both ends of the title (the right one is masked off), and Vel'dun's brackets end 537 twips short of QJO's.
- **Vel'dun's compass quest list has its own copy of Knotwork's movie.** Its `QuestItemList.swf` (Compass Navigation
  Overhaul) imports `jelidity\knotwork.swf` relative to itself, so it reads the one under
  `Interface/InfinityUI/HUDMenu/HUDMovieBaseInstance/`, not the journal's. Same frames and canvas, with a 30-twip
  black outline beneath each piece. New IDs put only on the journal's copy show there as the placeholder banner.
  `src/EnderalKnotworks/tools/02` writes both (2026-12-31).
- **Vel'dun UI loads its art at runtime.** Its journal's frame, tabs and XP bar are `loadMovie` calls on
  `deardiary_dm/quest_journal/*.swf`, so another menu can wear the same look without containing any of it
  (`src/QuestJournalOverhaul/tools/07-build-veldun.py`; worked in game 2026-12-23). The page divider is part of
  the frame picture at stage x 453; 07 moves it by showing the picture in masked strips. Its key icons,
  `skyui/buttonArtDD.swf`, use the same frames as QJO's (frame = key code).
  Text that two menus share (tabs, date, level) must be a copy of the journal's own field AND placement (scale,
  shadow, letter spacing), set through `getTextFormat`/`setTextFormat`: a look-alike shifts on a tab switch.
- **Ruffle previews a menu SWF without the game** (`@ruffle-rs/ruffle` in headless Chrome, serving the
  mods' `Interface` folders; fake data injected into a copy's `onLoad`). Fonts need a stand-in
  `gfxfontlib.swf` holding the font `fontconfig.txt` maps to. It does not do `textAutoSize` "shrink" or
  `$key` translation, and **cloning an IMPORTED sprite with `duplicateMovieClip` blanked the whole
  page**: place a second copy in the file instead. It says nothing about SKSE or the engine's calls.
- **QJO's quest gets its `enderal.json` "type" late.** The DLL writes it during the menu's
  `RequestQuestLocation` call, inside `DisplayQuestData`: read `quest.type` before that call and each quest
  shows Skyrim's own knotwork the first time it is looked at (in game, 2026-12-23; 08 checks the order).
- **Two menus that hand over to each other must place shared parts to the pixel** (tabs, level bar, date; user,
  2026-12-23). QJO's page copies the stock frame, band, arrow and tab-label field by tag out of Enderal's
  `quest_journal.swf` (`src/QuestJournalOverhaul/tools/08-dress-menu.py`). A look-alike label and a date placed
  from script sat 2-4 px off, because setting a text field's `_x`/`_y` aligns its box, whose corner is 2 px up
  and left of the origin a SWF placement uses. The stock bottom bar rests at y 732.
- **A name on a bare shape resolves to the clip around it** in AS2: `tab.arrowL._visible = false` hid the whole
  tab. Wrap the shape in a sprite.
- **The stock stats page has room for six categories** (rows Entry0-10, five below the current one). A seventh
  needs an `Entry11` and a taller `border`, or it does not show from the first (`add_category_row`, 01).
- **Fixed-width Scaleform text fields clip long Enderal titles.** QJO's list title (~625 px) and
  selected-quest title (~360 px) are single-line, so "Ask for Work at the Golden Sickle" showed as
  "…SICKL", and "Part of Something Momentous, Part III" (37 characters) is longer still. Setting
  `textField.textAutoSize = "shrink"` before the text (Scaleform's extension, already used by SkyUI
  and QJO) shrinks the font to fit. Check a UI change against the longest titles, not a typical one.
- **Enderal has no misc objectives.** The vanilla journal's "Miscellaneous" entry is filled from
  Misc-typed quests (vanilla behaviour, not verified against Enderal's engine), and all 23 of
  Enderal's are dialogue or ambient-scene holders with no objectives, as are those in our mods and
  in `reference/mods/`. QJO's Misc Objectives screen is therefore hidden while its list is empty.
  WD-129 fills it **without retyping any quest**: `enderal.json` gives NQ02, NQ25, NQ29 and NQ36
  `"category": "misc"`, and the patched menu's `SetQuests` gathers their open objectives (plus the
  engine's own Miscellaneous entry, if any) and builds the screen once after its loop, because
  `SetMiscObjectives` rebuilds from a single quest. Each row carries its quest's `formID` and `active`,
  which the screen's toggle sends to `ToggleQuestActive`. A collection with no open objective falls
  back to Side Quests.
- **A DLL that reads its data at load needs a game restart, not just a redeploy.** QJO reads
  `interface/quests/*.json` once at data load, so a running game keeps the old data. Overwriting
  files in an enabled MO2 mod needs no F5 (only added or removed files do).
- **Type cannot sort Enderal's questlines; SureAI's journal `Filter:` field can.** One type covers
  unrelated lines (DarkBrotherhood is Calia's companion line AND the Rhalâta arena), but every quest
  record carries a `Filter:` folder naming its line: `Characters\Jespar\`, `Characters\Calia\`,
  `Side Quests\Golden Sickle\`, `Side Quests\Bounty\`, `Main Quest\Act 2\`, ... Group by that, then
  hand-place the exceptions. In QJO the DLL copies a per-quest JSON `"category"` onto the journal
  entry (`ApplyCategoryOverrides`); the menu copies every member of an entry, so the extra field
  reaches it with no further plumbing.
- **A Scaleform section with no linkage ID can still be cloned:** `duplicateMovieClip` on an existing
  header in the movie's constructor gives a working copy (QJO's Companions and Guilds headers).
  Keep the movie's original last header as the last section, since its height code measures from it.
- **An empty QJO section shows no header** (2026-12-29, worked in game): `PopulateQuestCategory` hides it and
  gives the next header the same `_y`, so the chain of "previous" headers still holds; the list height drops
  50 px when its last section is empty, or the wheel scrolls past the end.
- **Enderal finishes quests with objectives still open** — optional ones (MQ03's "reach level 6") and
  alternative branches (NQ_G_01's three hand-ins). Any UI rule of the form "completed but last
  objective not completed ⇒ failed" misfiles them; QJO had exactly that. Only an explicitly FAILED
  objective means failure here.
- **The engine's journal list never contains a FAILED quest.** (In game 2026-12-21.) A quest that
  ends through a `FailQuest` log entry (all 22 of Enderal's failable quests: CQC01-06, CQJ01-06,
  FS_CQT01 "Brothers", MQ16, NQ01, ...) is flagged `kFailed` and dropped from `RequestQuestsData`'s
  `TitleList`, so it is in neither Completed nor Failed. Clearing `kFailed` and setting `kCompleted`
  around the call does NOT bring it back: the list is built from the player's own quest log and
  objective list, not the flags. QJO's DLL therefore builds the entries itself
  (`EventProcessor.cpp`, `AddFailedQuests`): title, the player's latest `questLog` entry for the
  quest (`TESQuestStageItem::GetLogEntry`), the objectives in the player's objective list, tagged
  `qjoFailed`, which the menu files under Failed. Test with `setstage FS_CQT01 100` (Brothers' fail
  stage; it also sets FS_NQR04 to 85, so use a throwaway save).
- **QJO's menu and the journal are two menus; hand over between them, do not merge.** (Decided
  2026-12-20; verified in game 2026-12-21.) QJO's `questjournal.swf` is its own modal `QuestMenu`
  with no tab row, so once there you could not reach General Stats or System. LT/RT (LB/RB until
  2026-12-29; those now scroll the objectives, which QJO did with LT/RT) in its
  `handleInput` call the DLL's `SwitchJournalTab(n)`, which saves the menu's state, hides it silently
  and opens the journal (`ThisFunctionMightOpenIt`). The journal-open handler then invokes
  `QJO_OpenTab(n)`. The engine's `RestoreSavedSettings` also picks a tab, in an unknown order, so both
  go through `_root.QJO_PendingTab` and whichever runs second applies it (`iCurrentTab` is
  undefined until `RestoreSavedSettings` has run).
- **Enderal's SkyUI 6.11 `SwitchPageToFront(aiTab, ...)` ignores `aiTab`**; it shows `iCurrentTab`.
  QJO's gamepad journal-key path relied on the argument, so with a gamepad active, pressing J opened
  the stock Quests page (always empty under QJO). Set the tab first (`QJO_OpenTab`), and decide by the
  **device that pressed the key** (`ButtonEvent::GetDevice()`), not `IsGamepadEnabled()`: keyboard J
  opens QJO's quest page, the gamepad's journal button opens System.
- **The XP bar must read Enderal's globals, not the engine's skill XP.** Enderal's experience is
  `PlayerExp` (`012596`), a running total; the bar is `(PlayerExp - Needed(level-1)) /
  (Needed(level) - Needed(level-1))` with `PlayerLevel` `012595`, `EXPMultSlope` `0D0EDB`, `EXPMult`
  `008D2B` and `ComputeNeededExpPoints` copied from `fs_src.zip`'s `Util.h`, exactly as SureAI's
  `HeroMenuPatch.cpp` does. Matched the Hero Menu in game.
- **Enderal pushes its own rows into General Stats on every journal open.** `_SAG_PC_StatsTrack_
  PlayerScript` (card game) and `_sag_activ_newstatsscripts` (Dice Jack) call
  `StatsFader.Page_mc.PopulateStatsList` with category `"0"`. A Stats-page rewrite must keep that
  function's signature. In game they read `Tavern Games - "Battle for Treomar": …` (the card game)
  and `Tavern Games - "Morala's Dice": …` (Dice Jack), victory ratios included, at the END of General.
  (The card game's ratio row reuses an old array for its category, and still shows.) Enderal's
  autosave script only re-arms its timer on journal close, so repeated tab hand-overs cause no extra
  saves.
- **A text field made at runtime (`createTextField`) draws every glyph as a box** in both menus, with
  `embedFonts` and `TextFormat.font = "$EverywhereBoldFont"`, bold or not (in game 2026-12-21): it
  finds its font by name, and the movies only import `gfxfontlib.swf`'s fonts as IDs. Add a sprite
  holding a `DefineEditText` bound to the imported font's ID and `attachMovie` it
  (`swfpatch._add_label_sprite`, through FFDec's `-swf2xml`/`-xml2swf`). Set size and colour with
  `setNewTextFormat`, never the font. **A size set on a field given a `$key` depends on the list**: it
  was ignored with ScaleformTranslationPP enabled and applied without it (in game 2026-12-21), so a
  size plus a scale drew labels tiny on plain Enderal. Set no TextFormat on such a field: scale the
  attached sprite, colour with `textColor`, right-align with `autoSize = "right"` (placing it from
  `textWidth` ran long labels past their mark). Test a UI change with that plugin on AND off.
- **Assigning a `$key` to a text field translates it, and reading `.text` back returns the
  translation.** That is how to reuse Enderal's own strings (all 11 languages) without a file: the
  Tavern Games category (tools/tavern.py) translates Enderal's keys through a hidden field and cuts off
  their "Tavern Games - " prefix.
- **SKSE reads `Interface\Translations\<name>_<LANGUAGE>.txt` only for enabled PLUGINS** (skse64
  `Translation.cpp` walks `plugins.txt`). A mod with no plugin gets no translation file loaded: a new
  `Quest Journal Overhaul Tavern_ENGLISH.txt` drew raw `$keys` in game. QJO's own
  `Quest Journal Overhaul_ENGLISH.txt` ($COMPANIONS, $GUILDS, BOUNTIES) shows on Basenderal only because
  another plugin there loads every file (probably ScaleformTranslationPP). QJO's menu now has its
  strings written in (tools/02), verified with that plugin unticked 2026-12-21. **Do not write keys into the engine's translator from a DLL**:
  `BSScaleformTranslator::translator.translationMap.emplace` at kDataLoaded crashed at startup on
  Basenderal, where another plugin had replaced the translator (a `LocaleManager` in the crash log).
- **A shape cannot be named for AS2.** Naming a placed `DefineShape` gives scripts nothing to reach;
  to drop a stock shape, remove its placement in the XML round trip (`swfpatch.name_instances` with
  a new name of `None`, single-frame sprites only).
- **Hiding a stock list without breaking it:** move it off screen (`_x = -4000`) rather than
  `_visible = false`, keep it as the input driver (keyboard, gamepad, every page state), wrap its
  `UpdateList` per instance to repaint your own drawing, and hold `bPointerHighlight = true` so its
  selection is always the centred entry. Used for the General Stats and System lists.
- **QJO's Hide Completed removes every runtime clip in `QuestsList_mc`** before it rebuilds. A header
  added there with `duplicateMovieClip` (Companions, Guilds) must be spared, or toggling deletes it;
  QJO's own headers survive only because they are placed on the timeline.
- **PrtScn while hovering a System settings slider locks the journal** - stock Enderal too (tested
  with the mod off, 2026-12-21). Not ours; nothing to fix.
- **QJO's `QuestMenu` must always declare `kUsesCursor`.** QJO set it only when no gamepad was active
  at construction, and hid the journal's leftover `CursorMenu` for everyone, so after a gamepad press
  the quest page had no mouse. Always set it (with `kUpdateUsesCursor`) and hide the leftover cursor
  only for a gamepad player.
- **`completequest` only sets the flag**: no stage runs and the objectives stay as they were, so it
  tests category sorting, not a real finish. `setobjectivedisplayed <quest> <n> 1` shows an objective
  that a quest's stage fragment would not (the bounties show theirs from the board script).
- **The "4E" in every date is the engine's, not a page's.** `SkyrimSE.exe` 1.7.104 formats the date with
  `"%s, %d:%02d %s, %d%s%s%s"` and then appends the literal `", 4E %d"`, so stock Enderal shows "4E 8234"
  everywhere. QJO drops it in its two menus only: `JournalBottomBar.SetPlayerInfo` (generator 01) and
  `GetInGameDate` in the DLL. Save/load and other engine screens still show it. [verified 2026-12-21]
- **Do not add a local to an AS2 function that reads `arguments` and declares no parameters.** FFDec's
  import put the new `_loc2_` in the register that holds `arguments`, which broke the level number
  (`SetText(arguments[1])`). Call a new method instead. A `must_have` check on the untouched line
  caught it. `patch_swf` now writes the SWF only after every check passes. [verified 2026-12-21]
- **Matching QJO's art to the journal's: compare the shapes, not only the placements.** Both LB rings
  are placed at alpha 154, but the journal's ring shape has alpha 153 in its own fills and QJO's is
  opaque. Text fields also need the same `CSMSettings` (gridFit) to draw the same size.
  `swfpatch` has `frame_colors`, `frame_matrices` and `csm_settings` for this. [verified in game 2026-12-21]
- **`RE::SpellsLearned::Event` does not say which spell.** `Actor::AddSpell` (AE id 38716) in 1.7.104
  sends it with the field never written, so `event->spell` is stack junk. Use the event as a signal and
  read the player's `addedSpells`. [verified 2027-01-02 from the disassembly, and a tome that did nothing]
