---
name: nexus-description
description: Write or restyle a mod's Nexus Mods page description and put it on the page through Chrome - built around the mod's own characters and lines and the screenshots already uploaded to the page, in BBCode, with no spoilers and no template look, then saved to the draft and checked in the live preview. Use when the user wants a mod page written, started, updated or made cooler, says a description is bland, "vibe codey" or too spoilery, or wants the page's images used in the text.
---

# Write a Nexus mod page description

The text lives in `src/<Mod>/nexus-description.bbcode` (committed). The page and the file must always
say the same thing: change both in the same turn. Worked example: `src/SunfiresLight/`
(Nexus Enderal SE mod 1232).

Do one mod at a time.

## 1. Gather the material

- **The voice:** `src/<Mod>/VOICE-SCRIPT.md` if there is one, otherwise the dialogue in the YAML.
  The best lines on the page are ones a character already says.
- **The facts:** the mod's README, its design doc in `arch-docs/`, its generators. Check every claim
  (what is sold, what gates the quest, where the door is, what it conflicts with). The old
  description is not a source, and design docs go stale: for what a mod changes in another, diff the
  records themselves.
- **The images:** the ones the user uploaded. The Media tab of the edit page lists them; read their
  URLs with JavaScript (`staticdelivery.nexusmods.com/mods/3685/images/<mod id>/...`) and look at
  every one before deciding where it goes. The captions are the user's own and often say where a
  place is. Never invent or generate a picture for the page unless asked.

## 2. Write it

What the user wants:

- **Open on a character's own line**, large, italic and centred, with the name under it and their
  picture below. Not a tagline, and not "This mod adds...". Only for a mod with characters of its own:
  on a UI mod's page (Quest Journal Overhaul) the user had the quote removed; open on the main image.
- **One image per section**, under a short centred heading, then two or three short paragraphs. Each
  picture shows what its section talks about.
- **Tell it in the world's terms first.** Mechanics come after, in plain words.
- **A warning or a promise from a character** goes in a `[quote]`, in their exact words.
- **One closing list, "Good to know"**: requirements, saves, compatibility, language, AI voices.
  One line each. Then one line of credit and the source link.

- **Details some players want and others don't** (where hidden things are, what changed from the mod
  it builds on) go in a list in `[spoiler]`, with its bold title **outside** the tag: a closed one
  shows only "Spoiler: Show". Even there, do not give away how the quest turns out.
- **Give a character's full name** the first time, in the short description too.

What the user has rejected:

- **No `[line]` dividers.** Headings, images and space separate the sections.
- **No spoilers.** That includes useful warnings: nothing about how the main story ends, what stops
  being possible late in the game, or how the quest turns out, and no section on the story's big discovery. The player may learn the setup, the
  danger and the reward. If a cut warning protects the player from losing the quest, say so to the
  user once and leave it out.
- **No bland template**: a section per feature, bold on every other phrase, "What he sells" / "How to
  start" headings, a sales pitch.

Also:

- No title at the top: Nexus prints the mod's name.
- Do not point to a mod whose page is not published, unless the user is publishing them together: the Master
  Tomes pages (1232, 1234, 1235) link to each other in a short list, "The other masters", before the credit line.
- **AI-generated voices are always disclosed** in the text, along with the fact that they do not copy
  Enderal's actors.
- Use the names players see, not EditorIDs (see the German names in `CLAUDE.md`).

## 3. BBCode

```
[center][size=5][i]"A line the character says."[/i][/size]

[b]Name, Title[/b]

[img]https://staticdelivery.nexusmods.com/mods/3685/images/<id>/<file>.png[/img][/center]
```

Headings are `[center][size=5][b]Heading[/b][/size]` with the image in the same `[center]`. A 1920x1080
image fills the column. An image in the text links to that upload, so replacing or deleting it in the
gallery means updating its URL here.

## 4. Put it on the page

Load the `claude-in-chrome` skill first, then batch the calls.

- Edit page: `https://www.nexusmods.com/games/enderalspecialedition/mods/<id>/edit/general`
  (`/edit/media` for images). If the mod has no page, Upload > Upload mod creates an unpublished
  draft from a name, a short description (350 characters) and a category. Propose those to the user
  before creating it.
- **Read the page's current text before you overwrite it.** If the user edited it on the site, carry
  their changes into the file instead of losing them.
- The editor is SCEditor over a hidden textarea. Set it from JavaScript and fire the events, or the
  page never notices the change:

  ```js
  const ta = [...document.querySelectorAll('textarea')].find(x => x._sceditor);
  const ed = ta._sceditor;
  ed.focus(); ed.val(text); ed.updateOriginal();
  ta.dispatchEvent(new Event('input', {bubbles: true}));
  ta.dispatchEvent(new Event('change', {bubbles: true}));
  ```

  `ta.value` is the current BBCode. For a small change, replace inside it and throw if nothing
  matched. Save becomes active a moment later, not at once.
- Click **Save**. Saving an unpublished draft is part of the request. On a page that is already
  live, saving changes public content at once: be sure the user asked for that page to be updated.
- **Never click Publish** unless the user asks for it.
- Leave the name, short description, category and tags as the user set them, unless asked.

## 5. Check it

Open `https://www.nexusmods.com/enderalspecialedition/mods/<id>` and scroll the whole description, to
the last line. Check in `.mod_description_container` that every image loaded (`naturalWidth` > 0) and
that removed text is gone.

Then tell the user, briefly, what they may want to fix themselves:

- a screenshot with the HUD or a "Talk" prompt in it (`tm` hides the UI, `tfc 1` frees the camera)
- the AI tags on the General tab: one for the mod's content (voices), and a separate media one that
  Nexus asks for when AI wrote the page description

## Keep this skill current

When the user rejects or asks for something about a page, add it to the lists in step 2.
