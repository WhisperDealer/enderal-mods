---
name: enderal-voice-lines
description: Voice an Enderal NPC's dialogue with Artlist (ElevenLabs) text-to-speech and get it speaking in game - shortlist voices with samples, direct each line from its context with bracketed cues, respell Enderal names so they are pronounced right, check and present the takes, convert them to lip-synced .fuz files under the engine's names, deploy and test. Use when the user wants an NPC voiced, a line re-recorded, a delivery or pronunciation changed ("too jumpy", "X is pronounced Y"), voice options compared, or a dialogue change needs new audio.
---

# Voicing an NPC

Worked examples in Master Tomes: Adrian Sunwright, 38 recordings for 43 lines, heard working in game
2026-12-24; Talia Flamedrink, 52 for 57, converted 2026-12-26. The script with each line's context and direction is `src/<Mod>/VOICE-SCRIPT.md`;
approved takes sit in `src/<Mod>/Voice/source/<VoiceType>/<Line ID>.mp3`.

You cannot hear audio. Say so, tell the user what to listen for, and never call a take good.
**Always give the full path of the file or page to listen to.**

## 1. Pronunciation (check before every generation)

Send the respelling to the voice only. The plugin's subtitle keeps the real spelling. When the user
corrects a name, add it here first, then redo **every** line that contains it (grep the plugin's
`DialogTopics`), not only the one they mentioned.

| Written | Said | Send as | Status |
|---|---|---|---|
| Pyrean | Pie Re An | `Pie-ree-an` | user's correction; take approved 2026-12-24 |
| Apothecarius | A pof e care re us | `Apothecairius` | user approved `D9D_1` 2026-12-26 ("really good"). As written it says "car" instead of "care"; hyphenated it drags |
| Myrad | My red | `My-red` | take approved 2026-12-26 (`DA5_2`) |
| Torius | Tour ree us | `Tour-ree-us` | take approved 2026-12-26 (`D85_1`) |
| 6136 (a year) | sixty-one thirty-six | `sixty-one thirty-six` | from the voice script |
| Nehrimese | | as written | take approved by the user |
| Dal'Marak | | as written | approved in `A7E_1`; the user raised no issue elsewhere |

Not yet settled: Sunborn, Sunwheel, Thalgard. Maren and Frostcliff go as written (takes approved 2026-12-26). Ask, or generate one short
line with the name and let the user judge before doing the rest.

## 2. Pick a voice

The **user** picks. The connector may be listed as `Higgsfield` or `Artlist`; the tool names carry
that name. Filter `list_voices` by gender, age and `language: "English"`; the result has no accent
field, so read it from the description. Shortlist up to eight with a reason each, and build a page
of their preview clips (`previewUrl`; free). Taken: Bradford is Adrian, Lea is Talia, Otto is the dead Arcanist, Declan Sage the Quartermaster, Father Christmas the cook, Clyde the Abbot, Ava and Mark the novices in the cellar, Christopher and Lily Wolff the Apothecarius and the novice of the last song, Adam (Serious, Rich, and Smoky; Polish, with the German cue) and Ellen (German built in, `"accent": "German"`) the Myrad Warden and his lover, Mark - Natural Conversations (American, with the German cue; not the cellar's Mark), Ava again and Zara - Soft (`"accent": "German"`) the bathhouse couple and her sister; Otto is also Magister Dal'Ran (Curarium, Dock Tower, Maren's room) and the cellar's Apothecarius; in The Hollow Man (user, 2026-12-27) Edward (British, Dark, Seductive, Low; German cue) is Corvan and, through a pitch and echo filter, the shade, Jane Doe - Intimate (German cue) is Isra, Curiosity the boy (the only boy there is), Ryan Kurk the prisoner, Adam - Engaging the wild mage; Lea is also Maren; Jarnathan (American, with the German cue) is the chapel's Magister (user, 2026-12-27). Sharing a voice is fine with the user, who wants to keep track: say when a suggestion is already in use. **Do not suggest Russell** (too British, like a TV presenter, wrong for a fantasy game) **or Samara X** ("way too much like an advert voice", user, 2026-12-27). That is about those two only: other British or similar voices may fit, so keep listing them (user, 2026-12-26). The user prefers English with a German accent; Otto is the only male voice described as German. Each voice offers its own accents in `get_model_config`: the British ones are British only. For those, start the text with the cue `[German accent]`: it is not read aloud, and the user kept both voices recorded that way. Lily Wolff is American only (`"accent": "British"` is refused, uncharged); offered her own accent or a `[British accent]` cue, the user took her own. **Check the accents before pitching a voice.** Otto's language list has no English: leave `language` out and send `{"accent": "German"}`.

Tell the user how a voice's accent fits the character. SureAI's own lines for comparison: extract
`sound\voice\skyrim.esm\<voicetype>\` from `L - Voices.bsa` (`bsa-extract`), then unpack the `.fuz`
with `LIPFuzer.exe -u`. Clone a voice only from a recording the user holds the rights to, so never
from Enderal's actors.

## 3. Direct and generate

- **Model:** Eleven v4 (`modelId` 3334), about 0.13 credits a character, cues included. Settings
  `{"language": "English", "accent": "British"}` (Talia: `"accent": "German"`, the audition the user chose her from); `voice_stability` 0-1 is the only other lever. One
  `generate_voiceover` call per line (`generate_batch` is images and video only). Pass the `folderId`
  the first result reports. If a result says `confirmation_required`, stop and ask.
- **Direction goes in square brackets before the words:** `[irritated] I'm not an idiot.` The tool
  says text is read word for word, but v4 performs bracketed cues and does not speak them (tested
  2026-12-24 by comparing durations with and without). A new model needs that test again.
- **Take the cue from the scene**: what the player just said, what he wants, how the line before
  ended. The voice script's direction column first, then the topic's prompt and conditions.
- **One mood per response by default.** Three cues in one short line made `A6C_1` jump from tone to
  tone (user, 2026-12-24). Change cue mid-line only where the text itself turns ("Yes! Well,
  actually..."), at most once or twice, between neighbouring moods. For an arc, describe it in one
  opening cue and raise `voice_stability`: `[dry, measured, gradually more intrigued]` at 0.8 is the
  `A6C_1` take the user chose.
- **Several responses under one topic are ONE read.** Generated apart, each starts in its own mood and
  the speech can jump between lines (A74, user, 2026-12-24; his other speeches passed, so do not
  redo approved ones for this). Send them as one text, a blank line between
  responses and one opening cue for the whole arc, then cut it with `scripts/split-take.py` and
  transcribe the pieces. List the topic's info in the converter's `$oneRead` so the pieces share a gain. A read spread over several infos goes in `$oneReadAcross`. The splitter takes the longest pauses, which can fall inside a line: if the transcripts show it, cut by hand from `silencedetect`'s times.
- **Redoing a line:** make two takes that differ in one thing (cue, stability or respelling) and let
  the user choose. Keep the old take until they have.
- **Grunts and death sounds:** the subtitle's `Uph....` or `Gah...` can be read out as a word (user, 2026-12-26,
  `D99_1` and `D9A_1`; Talia's other grunts passed). Bracketed cues alone fail with `PROVIDER_REQUEST_FAILED`, uncharged, so add
  unreadable breath letters: `[winded, exhales sharply] Hhff...`.
- **Hyphens in a respelling slow the word down** (`A-poth-e-care-ree-us` took 1.7 s, `Apothecarius` 1.0 s). Try the plain spelling first, then change only the wrong syllable, without hyphens (`Apothecairius`).
- Lines marked *(reused)* are generated once.

## 4. Collect and check the takes

Poll `get_generation_status` with up to 12 ids per call, then, with `$S` the scratchpad:

```bash
py -I .claude/skills/enderal-voice-lines/scripts/fetch-takes.py <session .jsonl> $S/takes A6C_1=<generationId> ...
powershell -NoProfile -File .claude/skills/enderal-voice-lines/scripts/transcribe.ps1 -Dir $S/takes -Match "A6*"
py -I .claude/skills/enderal-voice-lines/scripts/takes-page.py $S/takes $S/takes.html
```

`fetch-takes` reads the long signed URLs out of this session's own log
(`~/.claude/projects/<project>/<session>.jsonl`), so they are never retyped. `transcribe` uses
Windows' offline recogniser: it garbles names and British vowels, and only shows whether a cue was
spoken or a line cut short. `faster-whisper` in a venv is far better at this than Windows' recogniser and gives word times to cut by (2026-12-27; feed it audio decoded by ffmpeg, its own decoder fails). A read refused with `PROVIDER_CONTENT_SAFETY_VIOLATION` costs nothing: do not disguise or split it, ask the user for other wording. Look for **repeated sentences** too: Talia's `DB5` read said one twice (2026-12-26), which showed as a doubled transcript, a long duration and a wrong automatic split; a repeat between clean pauses can be cut out. Run several `-Match` groups at once. `-Match` takes `*` and `?` only.

## 5. Convert, deploy, test

1. Copy approved takes to `src/<Mod>/Voice/source/<VoiceType>/<Line ID>.mp3` or `.wav`, one file per line. The Line ID is the
   info's last three hex digits and the response number.
2. Run `tools/voice-files/11-voice-files.ps1 -Mod SunfiresLight` (or `WritingOnTheWall`) (about 20 s for 43 lines; only new or replaced
   takes are converted, `-Force` redoes all). It trims, levels, makes the lip-sync from the plugin's text and packs the `.fuz`. Reused lines, near-whispers, continuous reads and
   respelled words are the tables at its top. `$reuse` is in
   `voice-common.ps1`. Another mod uses the same scripts with its own `-Mod`; if its line IDs overlap with the tables there, key them by mod first.
3. The release needs `{ "from": "src/<Mod>/Sound", "to": "Sound" }` in `build/manifest.json`.
4. Run `12-verify-voice.ps1 -Mod <Mod>`, then build and deploy with the `mod-test-loop` skill. Voice files need no new save.
5. Give the user the quickest way to each line. For Adrian: `coc _SFL_SunwrightWorkshop`;
   `set _SFL_DebugOrderMember to 1` stands in for joining the Order (his post-induction lines), on a
   save they won't keep; `player.moveto FE004A50` is the Sunfire crystal on Basenderal.
6. **Before a release: the Artlist licence**, looked up 2026-12-26 from search excerpts of artlist.io (the site refuses automated reads,
   so not from the full text). AI output may be used commercially, and the AI plan comparison marks "Apps, software & games" as
   covered on every AI plan, for AI output only. The licence says AI output must be **clearly disclosed as AI**: say so on the mod
   page and in the README. The ban on standalone files is written for "Assets". The Terms of Use (dated
   2026-12-14, read in full 2026-12-26, section 14) call what a user generates "Output", assign it to the user and do not restrict its
   commercial use; only AI content made by Artlist counts as an Asset. They do not mention games, disclosure or repositories, and
   section 7 forbids training or cloning voices from the Voice Over tool, and reading the site by automated means: ask the
   user to open the Licence and Acceptable Use Policy pages.

Facts behind the converter, measured on SureAI's files or seen in game:

- **Name:** `Sound/Voice/<plugin>/<VoiceType EditorID>/<quest, 10 chars>_<topic, 15 chars>_<FormID, 8 hex>_<response>.fuz`.
  A light plugin's FormID has its load index zeroed (`00000A46`). An NPC with a Traits template uses the
  template's voice type.
- **Short topic names:** a 14-letter topic under a longer quest name follows the same rule (SureAI's `NQ10_Elfride`). When
  quest and topic together have 25 letters or fewer, the quest name is not cut (`banditdialogue_targetlost`). The converter refuses
  what is not proven.
- **Lines copied from SureAI hold every language**, Chinese first: check that the converter prints the English text.
- **Grunt loudness:** SureAI's attack, hit and death cries are as loud as speech (about -14 LUFS), so they need no special level.
- **Format:** xWMA, 44.1 kHz mono, 48 kbps. **Loudness:** SureAI's spoken Magister lines sit around
  -14 LUFS, and raw takes are 5-13 dB quieter. Mutters go to -20, a near-whisper to -18.
- `xwmaencode`, `LipGenerator` and `LIPFuzer` are in Skyrim SE's `Tools/`. LIPFuzer's `-i` filter
  matched nothing on a full file name, so each line gets its own folder.

`Voice/<VoiceType>.takes.tsv` records the text each take was made from; commit it with the takes. When
the plugin's text changes, the converter and `12-verify-voice.ps1` both fail until the line is recorded
again. `-AcceptText <Line ID>` is only for a change nobody can hear, such as a comma.
