---
name: ui-emblem-art
description: Design, generate and fit new emblem art for a Scaleform UI mod, end to end - pitch Enderal-themed ideas from the game's own lore, generate concepts with Artlist (Nano Banana 3) in the UI's existing ink style, hand the user a contact sheet, make a matched variant (whole/broken) as an edit, enlarge or shrink the emblem inside its ornament, trace it to vector and import it as a new labelled frame, point the menu at it, compare its size with its siblings, deploy and test in game. Use when the user wants a new or redrawn knotwork, header emblem, endpiece or icon (Quest Journal Overhaul's knotworks, or another UI mod's), wants one resized, or wants ideas for one.
---

# UI emblem art

Worked example: Quest Journal Overhaul's knotworks, frames 17-31 of `knotwork_endpieces.swf`
(Golden Sickle, Rhalâta, Holy Order, Calia, Jespar, the Enderal logo, guild banner, coin purse,
hourglass pair, two ravens, open book, barred arena gate). Helpers: `tools/ui-art/ui_art.py` (README beside it). The
`ui-art-reviewer` agent gives a second opinion on size and legibility before the user looks in game.

Run commands from the repo root. Keep downloads and intermediate art in the session scratchpad
(`gen-<name>/`); only the chosen, fitted PNG goes into the mod's `art/`.

## 1. Ideas (when asked for some)

- **Ground them in Enderal, not Skyrim.** Check names against the game's own text before using them:
  `grep -rli "<term>" reference/base/Skyrim/Books reference/base/EnderalFS/Books`, quest names via
  the oculory-rag `game_search` if it works. Recurring, verified motifs: the High Ones and the Cycle,
  the Sun Temple and its sun, the Lightborn, the Holy Order, Arcane Fever, the Black Guard,
  Rhalâta, the Golden Sickle. Flag anything you only remember from the story as unverified.
- Give 4-6 ideas, one line each with why it fits, and **recommend one**. Prefer bold silhouettes
  with few large shapes: the emblem is drawn ~140 px wide in game, and again huge and faint as the
  page background.
- Don't reuse a motif already taken (QJO: eye, sword, sun, daggers, face mark, purse, banner,
  hourglass, ravens, heart, open book, wheat, coins, branches, Enderal logo). For a header that groups others' content (Companions,
  Guilds) pick something that names nobody, so a modded entry fits under it too.
- When an idea "isn't intriguing", replace the emblem's subject rather than restyling it, and
  generate two or three of the new ideas so the user can compare pictures (clasped hands -> ravens).
- Paired sections (Completed/Failed) work best as one object in two states.

## 2. Generate concepts (Artlist MCP)

Load the tools in one ToolSearch: `select:mcp__claude_ai_Higgsfield__generate_image,mcp__claude_ai_Higgsfield__get_generation_status`.

```
generate_image(
  prompt   = <template below>,
  input    = {"assetId": "<style reference>"},
  modelGroupId = 686,                       # Nano Banana 3
  settings = {"aspect_ratio": "4:1", "num_images": 4, "quality": "2K",
              "background": "opaque", "rendering_speed": "HIGH"},
  folderId = <the MCP Session folder id the first result reports>)
```

- **Cost:** 640 credits per batch of four (2K). The user has said not to worry about credits this
  month (2026-12), but Artlist now returns `approval_required` over 200: ask, then `approve_generation`. Still report the batch cost and roughly what's left after each batch. If a
  result says `confirmation_required`, stop and ask.
- **Several references, each with a stated job.** `input` takes an array. Number them in the prompt:
  finished sister pieces first as the LAYOUT ("copy their layout, not their emblems"), the old piece
  only for its EMBLEM, the stock sheet for ink style. **The first image sets the proportions**: a
  wide old piece in first place gives results nearly twice too wide. QJO's compact sister pieces, as
  `{"generationId", "outputIndex"}`: Jespar `01a29fd3-5cb8-7e14-a3e3-e767796f1493` 3 (the plainest,
  best first), Golden Sickle `01a29fdd-71ba-7528-a90b-53e1ccc9ec20` 2, Bounty
  `01a29ff5-9d48-7de0-882e-d6a117bbdd6a` 1.
- **When proportions or an exact emblem must hold,** build a correctly proportioned guide locally
  from our own art, upload it, and ask for an edit of the missing part only. The model still
  redraws details (it changed the Rhalâta eye): compare the emblem with the original and paste the
  original blobs back.
- **To redraw one stretch of a finished piece** (the right sides of the Companions and Guilds headers,
  2026-12-29): blank only that stretch, paste the neighbour that must match (the Holy Order header's knot
  and bracket) beyond it, upload that as image 1 and a sister piece as image 2, and ask for ONLY the gap to
  be filled, saying what turns into what. All eight results were usable. Then join at a column where the
  original and the result agree, keeping every original pixel left of it.
- **Style reference:** QJO's is asset `ba5544c5-b5a2-4452-8aff-ec8bb3011291` (stock endpieces,
  black ink on white). For another UI, render its own pieces:
  `py -I tools/ui-art/ui_art.py frames <swf> <sprite> ref.png --frames 1,2,3,5,13 --sheet --zoom 8 --scale 1 --no-labels`,
  then upload it with `upload_image`. **Ask the user before uploading** any file from the game or
  another author's mod: it sends their content to an outside service.
- **Prompt template** (QJO; adapt the layout sentence to another UI's ornament):

  > A horizontal quest-journal title ornament in the exact style of the reference sheet: flat
  > black ink on a plain white background, interlaced Celtic knotwork, no shading, no colour, no
  > text. Layout like the reference endpieces: a thin tapering tail on the far left that thickens
  > into knotwork, an emblem placed about two thirds of the way to the right, then knotwork that
  > ends in a square bracket at the far right edge. The emblem is compact, about as tall as the
  > knotwork band around it: **<the emblem, concretely: shapes, pose, parts>**. **<what it stands
  > for, and "belonging to no particular faction" if generic>**. Bold, clean, solid silhouette with
  > few large shapes that reads clearly when shrunk small.

  For a **compact quest piece** (see "Two layouts" in section 4) replace the layout sentences with:

  > Compact, about 2.5 times as wide as tall. The bracket at the far right sends out a short band of
  > interlaced cords that run into a large emblem close to the bracket and wrap around it, passing
  > over and under with clean white gaps, so the knotwork visibly draws the emblem: **<which cord
  > does what>**. The emblem is taller than the band. On the left one small knot and a short, plain,
  > tapering trail. **<what to leave out>**.

- Poll `get_generation_status` until done. **The inline preview often shows only three of the four,
  and the user cannot see the tool's own view in this CLI.** Always fetch all four and give the
  user the sheet's full path in the same message as your notes:

  ```
  py -I tools/ui-art/ui_art.py fetch "<scratchpad>/gen-<name>" <name> <assetUrl 1> <assetUrl 2> <assetUrl 3> <assetUrl 4>
  ```

  Then read `sheet.png` yourself and describe each concept in a line, with a recommendation.
  Judge concepts at their real proportions, light on dark, beside finished siblings, all scaled to
  one bracket height: a concept that looks right alone can be a fifth too wide. Give the width too.
  For a close-up of the emblems: `sheet out.png img-1.png ... --crop 2300,0,3100,1024`.

## 3. Variants and edits

- **A matched pair** (whole/broken): generate the second as an edit of the chosen output, so both
  keep the same knot: `input = {"generationId": <id>, "outputIndex": <n-1>}` and a minimal prompt
  naming only the change and ending "Keep everything else identical: the same knotwork, tail,
  bracket, layout, line weight, flat black ink on white, no shading, no text."
- **Recolour a part** (a banner's cloth flipped to solid ink) or small fixes: do them locally with
  PIL on the PNG rather than paying for another batch.
- **Pick for the trace, not only the look:** fine dust, sand grains, dotted lines and hairline
  cracks vanish or become noise at in-game size. Prefer solid drips, shards and fills.

**What this user asks for** (from the QJO rounds):

- The emblem is the focus; everything left of it is small and secondary. Scenery (a campfire, a
  long coin stream, tentacles) was cut or shrunk every time, and a simple brief means simple art.
- The knotwork should *become* or bind the emblem, never stop dead at its edge. A cord or branch
  that passes behind must come out the other side as one continuous line.
- Thin wisps read as "too faint". To keep an old trail but smaller, keep its original strokes and
  shorten it; don't have it redrawn finer.
- They pick by number and add tweaks ("4 with the trail shortened"): do such tweaks locally on the
  chosen PNG, and change only what was named.

## 4. Fit the emblem's size

**Two layouts, two centre lines** (QJO; distance from the right edge to the centre of the emblem's
box, in bracket heights; the bracket is 291 twips):

| Pieces | Emblem centre | Whole piece |
|---|---|---|
| Section headers, and the wide pieces (Holy Order is the standard) | about 5 | up to 3300 twips wide |
| Compact quest pieces: Golden Sickle, Rhalâta, Calia, Jespar, Bounty | **3.68** (1071 twips) | 2035-2293 wide, 691-880 tall |

Line a compact piece up with `align` (no generator hits the line by itself):

```
py -I tools/ui-art/ui_art.py components <art.png> 0 0 4096 1024 <scratch>/lab.npy   # the emblem's x range, and the plait's
py -I tools/ui-art/ui_art.py align <art.png> <scratch>/fit.png EX0 EX1 SX0 SX1
```

Measure the emblem over **all** its parts, hilt to blade tip: leaving out one outer arc of Calia's
mark put the next piece 8 px off. Pick `SX0..SX1` in plain plait, clear of emblem and bracket. To
shorten a trail, scale it down progressively in both directions; squashing only its width crumples
the tip.

For the wide pieces the older sizing applies:

Stock bracket height fixes each piece's scale, so a small emblem stays small. QJO's settled sizes
(ink height of the whole frame, as `frames` prints it): Guilds banner 658, purse 642, hourglass 604, forearms 564 twips,
Holy Order/Enderal larger; the user called 1.5x "a little too big" on the hourglass and approved 1.3x.

```
py -I tools/ui-art/ui_art.py components <art.png> X0 Y0 X1 Y1 <scratch>/lab.npy      # box round the emblem
#  read lab.png: which numbered blobs are the emblem? (EDGE blobs are knot)
py -I tools/ui-art/ui_art.py enlarge <art.png> <scratch>/lab.npy <scratch>/big.png 1.3 X0 Y0 --keep 1,2,4
#  or --cols XL XR to keep every inner blob between two columns; --pad for a spill below
```

Look at the result at full resolution before using it (a downscaled sheet can hide or invent
problems). Then copy it to the mod's `art/`.

## 5. Trace, import, point the menu at it (QJO)

1. `tools/emblems.py`: a `NAME_KNOTWORK = (<next frame>, "<Label>")` with a comment saying what it
   is, who chose it, what it replaced and what was tried; wire it into `EMBLEMS` if it is a
   section's emblem.
2. `tools/06-faction-knotwork.py`: import it, add it to `knots`, add `"<Label>": ("knotwork-<x>.png", <tail fraction>[, scale])`
   to `ART` (a piece under 3300 twips, so any compact one, is not compressed: use 0.3; otherwise tail fraction ~0.3: the thin tail's share of the width, compressed to fit 3300 twips),
   and update the docstring's frame list. 06 traces with `potracer` (`py -m pip install potracer`),
   imports each SVG over a copy of the plain endpiece and checks the bracket, grey fill and box.
3. `tools/02-patch-menu.py` for a header (`replace_once` on its `gotoAndStop("<stock label>")`, plus a
   `must_have` entry); `tools/03-text-and-categories.py` for per-quest pieces (`"type"` = label).
   **`backgroundKnot` is QJO's private sprite 272**, not the shared one: check which sprite a clip
   uses before sending it to a new label, or it plays through every frame and flickers.
4. Run 06, then 03 if quests changed (08 reads where each frame's art starts, so it always follows 06) (restore `mapping.json` after: `git checkout -- src/QuestJournalOverhaul/interface/quests/categories/mapping.json`), then 02, then 08 and 07 (they dress 02's page).
5. Compare sizes: `py -I tools/ui-art/ui_art.py frames src/QuestJournalOverhaul/interface/resources/knotwork_endpieces.swf 17 <scratch>/cmp.png --frames <siblings>,<new>`
   and read the picture; for compact pieces add `--frames 17,18,20,21,25 --line 1071` and check that every
   emblem straddles the red line. Also confirm that only the intended frame changed. For a pair, `diff <swf> 17 <A> <B> <scratch>/diff.png` shows that only the
   intended part differs. Or hand the frames to the `ui-art-reviewer` agent.

**Another UI mod:** find the sprite and its frame labels (`ffdec -swf2xml`, or `frames` to see
them), copy 06's three parts (`fitted` to scale onto the stock pieces' metrics, `svg` to trace,
`placeholders_and_frames` + `-replace` to add labelled frames) into that mod's own generator, and
pin the upstream SWF's hash as 06 does. Measure the stock pieces' right edge and bracket first.

## 6. Build, deploy, test

```
powershell -NoProfile -ExecutionPolicy Bypass -File build/build.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .claude/skills/mod-test-loop/scripts/deploy.ps1 -Release "Quest Journal Overhaul - Enderal Conversion"
```

Tell the user what to look at and how to make it appear. A **DLL** change needs a game restart; art
and SWF changes need only a reload. Console help for making a section show:

- Start a quest: `startquest <EditorID>`; if it shows nothing, also `setobjectivedisplayed <EditorID> <index> 1`.
- Fail a quest: find its fail stage (a log entry with `- FailQuest` in its YAML) and **read the
  stage's script fragment first** (`reference/base/EnderalScripts/source/scripts/qf_<edid>_*.psc`)
  for side effects; say them and suggest a throwaway save. Brothers: `setstage FS_CQT01 100`.
- **Never `setstage` a main quest** the save has not reached (CLAUDE.md, Gotchas).
- The engine's journal never lists failed quests; QJO's DLL adds them (`AddFailedQuests`).

## 7. Commit

When the user approves in game: branch if on main; update the comment in `emblems.py`, 06's and
02's docstrings, the mod README, `arch-docs/enderal/skse-and-scaleform.md` (the frame list), the
mod's row in `CLAUDE.md`, the PR description (summary bullet + ticked test) and the memory note.
Don't commit `images.txt`. Report the commit, the PR link and the credits used.
