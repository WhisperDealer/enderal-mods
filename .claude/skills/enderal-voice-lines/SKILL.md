---
name: enderal-voice-lines
description: Voice an Enderal NPC's dialogue with Artlist (ElevenLabs) text-to-speech and get it speaking in game - shortlist voices with samples, direct each line from its context with bracketed cues, respell Enderal names so they are pronounced right, check and present the takes, convert them to lip-synced .fuz files under the engine's names, deploy and test. Use when the user wants an NPC voiced, a line re-recorded, a delivery or pronunciation changed ("too jumpy", "X is pronounced Y"), voice options compared, or a dialogue change needs new audio.
---

# Voicing an NPC

Worked example: Adrian Sunwright (Master Tomes), 38 recordings for 43 lines, heard working in game
2026-12-24. The script with each line's context and direction is `src/MasterTomes/VOICE-SCRIPT.md`;
approved takes sit in `src/MasterTomes/Voice/source/<VoiceType>/<Line ID>.mp3`.

You cannot hear audio. Say so, tell the user what to listen for, and never call a take good.
**Always give the full path of the file or page to listen to.**

## 1. Pronunciation (check before every generation)

Send the respelling to the voice only. The plugin's subtitle keeps the real spelling. When the user
corrects a name, add it here first, then redo **every** line that contains it (grep the plugin's
`DialogTopics`), not only the one they mentioned.

| Written | Said | Send as | Status |
|---|---|---|---|
| Pyrean | Pie Re An | `Pie-ree-an` | user's correction; take approved 2026-12-24 |
| 6136 (a year) | sixty-one thirty-six | `sixty-one thirty-six` | from the voice script |
| Nehrimese | | as written | take approved by the user |
| Dal'Marak | | as written | approved in `A7E_1`; the user raised no issue elsewhere |

Not yet settled: Sunborn, Sunwheel, Thalgard, Apothecarius, Maren, Myrad, Frostcliff, Torius. Ask, or generate one short
line with the name and let the user judge before doing the rest.

## 2. Pick a voice

The **user** picks. The connector may be listed as `Higgsfield` or `Artlist`; the tool names carry
that name. Filter `list_voices` by gender, age and `language: "English"`; the result has no accent
field, so read it from the description. Shortlist up to eight with a reason each, and build a page
of their preview clips (`previewUrl`; free). Bradford is taken: he is Adrian.

Tell the user how a voice's accent fits the character. SureAI's own lines for comparison: extract
`sound\voice\skyrim.esm\<voicetype>\` from `L - Voices.bsa` (`bsa-extract`), then unpack the `.fuz`
with `LIPFuzer.exe -u`. Clone a voice only from a recording the user holds the rights to, so never
from Enderal's actors.

## 3. Direct and generate

- **Model:** Eleven v4 (`modelId` 3334), about 0.13 credits a character, cues included. Settings
  `{"language": "English", "accent": "British"}`; `voice_stability` 0-1 is the only other lever. One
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
  transcribe the pieces. List the topic's info in the converter's `$oneRead` so the pieces share a gain.
- **Redoing a line:** make two takes that differ in one thing (cue, stability or respelling) and let
  the user choose. Keep the old take until they have.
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
spoken or a line cut short. Run several `-Match` groups at once. `-Match` takes `*` and `?` only.

## 5. Convert, deploy, test

1. Copy approved takes to `src/<Mod>/Voice/source/<VoiceType>/<Line ID>.mp3` or `.wav`, one file per line. The Line ID is the
   info's last three hex digits and the response number.
2. Run `src/MasterTomes/tools/11-voice-files.ps1` (about 20 s for 43 lines; only new or replaced
   takes are converted, `-Force` redoes all). It trims, levels, makes the lip-sync from the plugin's text and packs the `.fuz`. Reused lines, near-whispers, continuous reads and
   respelled words are the tables at its top. `$reuse` is in
   `voice-common.ps1`. For another mod, copy `11`, `12` and `voice-common.ps1` and change the names there.
3. The release needs `{ "from": "src/<Mod>/Sound", "to": "Sound" }` in `build/manifest.json`.
4. Run `12-verify-voice.ps1`, then build and deploy with the `mod-test-loop` skill. Voice files need no new save.
5. Give the user the quickest way to each line. For Adrian: `coc _SFL_SunwrightWorkshop`;
   `set _SFL_DebugOrderMember to 1` stands in for joining the Order (his post-induction lines), on a
   save they won't keep; `player.moveto FE004A50` is the Sunfire crystal on Basenderal.
6. **Before a release**, ask the user to confirm that their Artlist licence covers sharing the generated
   audio in a released mod and in this public repo. Not checked as of 2026-12-24.

Facts behind the converter, measured on SureAI's files or seen in game:

- **Name:** `Sound/Voice/<plugin>/<VoiceType EditorID>/<quest, 10 chars>_<topic, 15 chars>_<FormID, 8 hex>_<response>.fuz`.
  A light plugin's FormID has its load index zeroed (`00000A46`). An NPC with a Traits template uses the
  template's voice type.
- **Format:** xWMA, 44.1 kHz mono, 48 kbps. **Loudness:** SureAI's spoken Magister lines sit around
  -14 LUFS, and raw takes are 5-13 dB quieter. Mutters go to -20, a near-whisper to -18.
- `xwmaencode`, `LipGenerator` and `LIPFuzer` are in Skyrim SE's `Tools/`. LIPFuzer's `-i` filter
  matched nothing on a full file name, so each line gets its own folder.

`Voice/<VoiceType>.takes.tsv` records the text each take was made from; commit it with the takes. When
the plugin's text changes, the converter and `12-verify-voice.ps1` both fail until the line is recorded
again. `-AcceptText <Line ID>` is only for a change nobody can hear, such as a comma.
