---
name: enderal-vision
description: Build a vision of the past for Enderal SE without the Creation Kit - a voiced ghost acting out what happened in a room, with SureAI's own flashback effect (as in "The Voice from the Water", "Fleshless" and Calia's castle) - from reading the room's clues and pitching the story, through lines and voice, the ghost, scene script and trigger, to the in-game tuning. Use when the user wants a flashback, vision, echo, memory or ghost scene, wants a corpse or a room's story explained, or wants an existing vision changed or tuned.
---

# A vision of the past

Worked example, verified in game 2026-12-26: the dead Arcanist in the monastery's Warmth Room
(Master Tomes: The Writing on the Wall). Generator `src/WritingOnTheWall/tools/13-visions.ps1`, scripts `_TWW_ArcanistVision.psc`
(scene) and `_TWW_ArcanistBody.psc` (trigger). **Copy these and change them**; do not start afresh.
The living cook's shouts, a dialogue quest at priority 100: `15-mad-cook.ps1`. Second example, same day: a murder with **two ghosts**, a cut to black and a free player, in the kitchen
(`14-kitchen-vision.ps1`, `_TWW_KitchenVision.psc`, `_TWW_KitchenPot.psc`). For anything new prefer the latest, `19-song-vision.ps1` with `_TWW_SongVision.psc`.
Design notes: `arch-docs/MasterTomes/design-elementalism.md`, "Visions of the monastery's last days".

## 1. Read the room, then pitch

The props usually tell the story already. List every ref in the cell with its base's EditorID, render
the room with `cell-render`, and read every note of that mod. (The Warmth Room had an empty poison
bottle, plenty of wood and food, dead fires and one bedroll.) Check that nothing explains it already.

Give the user a few short causes with your pick, then the scene as a table: what is seen and heard, and
the line. Say which facts are **our invention**. Settle story, trigger and lines before recording.
Keep it to one or two ghosts, five to eight short lines and about a minute.

## 2. Voice

`enderal-voice-lines` covers casting, recording and conversion. For a vision:

- The user chooses the voice. Test the line that carries the turn first, then record all lines as **one
  read**, and list its infos in `$oneReadAcross` (`tools/voice-files/11-voice-files.ps1`) so they share one gain.
- `split-take.py` cuts at the longest pauses, which are often inside a line. If the transcript shows
  that, cut by hand from `silencedetect`'s times.
- A transcript far worse than its siblings' suggests a rushed take. Record a slower one.

## 3. The effect

`_00E_PlayerFunctions.GetVisionControl()` returns SureAI's `_00E_VisionControl`:

| Call | Does | Does not |
|---|---|---|
| `VisionEffectNoTimestop(<ghosts FormList>, <actors to freeze>)` | colours, blur, particles, drone, silence; slows the player; ghosts glow at half alpha | lock the player |
| `VisionEffectNoTimestopStop(None, None, True)` | undoes it | - |

- Stop's third argument **True** leaves the player where they are; **False puts them back where the vision
  began, which is what the user wants** (as SureAI's do). Disable the ghosts first if one stands there.
- Pass `None` for the ghosts at Stop: it sets every listed actor back to full alpha.
- **Both calls take the game some seconds.** Pose the ghost before Start. Give the controls back before Stop.

## 4. Records (all in the generator)

| Record | Shape |
|---|---|
| Quest | its own, `StartGameEnabled` + `0x10`, in the SEQ (`Write-Seq`). `Say()` needs it running |
| Ghost NPC | Traits template on the corpse's NPC, for the same face. **The voice type comes from the template too**, so set `Voice:` on that record |
| Ghost ref | persistent, initially disabled, on the navmesh, clear of furniture and of the player's way in |
| Lines | one topic each; the branch has **no TopLevel flag**, so the player is never offered them; `GetIsID` = the ghost |
| Movement | one travel package per spot, swapped by a Global; the marker's heading is where he faces |
| Props of that night | refs under one initially disabled enable parent (the fires were burning again) |
| Trigger | a script on the corpse's NPC base: `BlockActivation` on load until played, not in combat. Assert that the base is placed once |

A cell override holds the header and our refs only. If another generator writes a record you need to
change (here `09` owns the corpse's NPC), change it **there**, or the next run undoes it.

## 5. The scene script

- `RegisterForSingleUpdate` from the trigger, then one long function. Lock everything but looking.
- **`Say()` turns the speaker's head to the player.** Call `SetLookAt(target)` before it and again 0.1
  and 0.5 s after, and wrap the scene in the player script's `StopRandomHeadTracking()` /
  `ResumeRandomHeadTracking()`.
- **Let each idle play to its end.** `PlayIdle` returning True does not mean it was seen. Measure it:
  `py -I .claude/skills/enderal-vision/scripts/clip-length.py idledrinkpotion` (5.67 s; cutting it at
  3.5 s showed only a twitch of the arm). When an idle looks wrong, **measure before swapping it**:
  the swap to `IdleDrink` was a guess, and was worse.
- Walk him while he speaks: `EvaluatePackage()` at the right second of the line, poll the distance, and
  `MoveTo` as a last resort. Move the player aside at the start if they stand on his path.
- **Falling where the corpse lies:** hide the corpse with `SetAlpha(0)`. Read its head and feet with
  `NetImmerse.GetNodeWorldPositionX/Y` (`NPC Head [Head]`, `NPC L Foot [Lft ]`, `NPC R Foot [Rft ]`; the
  plugin's ragdoll data gives joints, not positions). Move his marker to the feet, turned along the
  body; `Kill()`, then a small `ApplyHavokImpulse` along it (15 was right); then fade him out and the
  corpse in. Close enough, never exact.
- `Debug.Trace` each step with `Utility.GetCurrentRealTime()`: it showed a 6 s gap before the crouch.
- **Add no script property once a save runs the quest**; use `Game.GetFormFromFile`.
- Never name a variable `length`: it is a reserved word.

**The player walks freely** (`DisablePlayerControls(False, True, True, False, True, True, True, False)`), with
no fade and no teleport at the start: the user had both removed.

**Two people, a killing, a cut to black** (all seen working in game 2026-12-26):

- **A line is lost if its speaker is still speaking.** Wait the converted `.fuz`'s length + 0.5 s
  (3.7 s for a line of 3.67 lost the next one). Start a gesture after `Say()`, not before.
- **Look at a marker at the height of the thing**, not at the thing: a pot's origin was on the floor.
- **Killing: `PlayIdleWithTarget(pa_1HMKillMoveShortB 0F469B, victim)`**, both with `SetGhost(False)` and the
  weapon drawn. `attackStart` and `attackPowerStartInPlace` are refused outside combat. The blade lands at
  0.5 s; the move is 2.7 s long, so remove nobody before it ends.
- **Cut to black:** `FadeToBlackHoldImod.Apply()`, later `.PopTo(FadeToBlackBackImod)`; `.Remove()` at the end.
- **Furniture (stirring a pot):** SureAI's furniture package on an invisible twin of the furniture. An actor
  enabled there is using it at once; one moved there took over 3 s, so disable, move, enable.
- **No standing about:** let actions overlap lines, and turn a man where he has got to by moving his
  marker there, instead of having him wait at a fixed one.
- **Kill-scene sounds** (`NPCKillChop`, `NPCKillGore`...) are descriptors only: add a `SoundMarkers` record.
- **A ghost with somebody else's face has that NPC's voice type**: file the recordings under it.
- **Never put a script on their placed object through our cell override**: the pot vanished in a new game,
  though old saves showed nothing wrong. Lay an activator of ours over it (`_TWW_KitchenPotAct`: an invisible
  model with collision, a hair larger). **Test every trigger in a new game too.**
- **Scale a cover about the middle of what it covers, and test it with rays.** A model's origin can be at the floor: 1.04 about it lifted the
  kitchen's cover, and 35% of the lines of sight met the real pot first (measured 2026-12-27, after the user stirred it).
- **A paired kill move can be refused, cause not known.** In the cellar it was refused in all three logged runs after a save was loaded IN the dormitory, and taken in
  both after walking in, from the same places, new actors or not (2026-12-27). `pa_1HMKillMoveShortA 0F469A` was then taken where `ShortB` is refused (seen in game the same day): ask for several. Test both ways in, and always have the blow fall behind one cut to black as the way out.
- **Loading a save while a scene runs leaves our placed ghosts behind**: standing there before the scene, without clothes (user, the cellar, 2026-12-27). A cleanup registered
  for the "Loading Menu" did not run: the loaded save had never registered it. `_TWW_CellarVision.psc` now makes its people new for each scene (`MakeNew()`,
  `PlaceAtMe`) and deletes them after it. Works in game there (user, the same day).
  The other eleven do the same through `_TWW_VisionGhosts.psc` (`Make`, `Settle`, `Glow`, `Remove`), not yet seen in game. **Start a new vision with it**, and pass no list to the effect:
  it would switch the placed ghosts on.
- **Test each vision by WALKING IN through the door, not only from a save inside the room.** The kitchen's cook then came up at a cleaver in the garden,
  180,000 units off and already "seated" (three runs of three, 2026-12-27; never from a save inside). `MoveTo`, disable and enable, another package and even a
  fresh `PlaceActorAtMe` actor all ended there; the stove itself was in its place. Why the engine does it is not known.
  `SetPosition` brought him back but left him counted as seated, and with no package of ours: he then runs `_DefaultMasterPackage 03EAB9`, a sandbox that uses
  furniture, and the scene broke again (user, 2026-12-28). Since then he uses no furniture: a DoNothing package, `StandAtPot()` pins him to a marker and plays
  `IdleCookingPotEnterInstant` (`_TWW_KitchenVision.psc`; works in game, start to finish, 2026-12-28). **Never leave a ghost without a package.**
- **A trigger the script switches off can stay off after a reload.** Loading an earlier save in the same session did not bring the kitchen's back, and the player used the
  real pot (user, 2026-12-28; restarting the game cured it). `_TWW_LoadGuard` (`27-load-guard.ps1`), an alias on the player, switches the triggers of unplayed visions on after every
  load (works in game, the same day). Add a new vision's trigger there if its script disables it, and **test every vision a second time after a reload without restarting**.
- **Check that a sound's file ships.** `_00E_MC_Calia_ItTransformationStartM` names a wav that is in no archive.
- **The heartbeat means the madness is taking someone.** Leave it out where a person is only curious or afraid (user, the Abbot's room, 2026-12-26).
- **Measure a sound before playing it.** `_00E_MQ10a_HeartbeatM` is 17 s long and ran on after the vision (user,
  2026-12-26). Keep what `Play()` returns and call `Sound.StopInstance()` on it at the end.
- **A drawn weapon goes back by itself** unless the package running has the `WeaponDrawn` flag, and then the kill move is refused
  (`PlayIdleWithTarget` returned False behind the black, 2026-12-26). Give her a second package at the same spot with the flag.
- **Madness shows in the eyes alone** (user, 2026-12-26), with no red shader on the person. **`SetEyeTexture(097C1E)` cannot be seen in a vision:** it brings
  SureAI's dull pink iris but not the glow, which is in their eye mesh, and the effect tints the picture blue. Play our `_TWW_MadEyesFemaleFX` (`EE0`) as well: a red
  light in each eye (`20-mad-eyes.ps1`; `MadEyes()` in 18 and 19), verified in game. Stop it before the ghost fades or is disabled. A man takes
  `_TWW_MadEyesMaleFX` (`EE2`, on the kitchen's cook; verified in game). Both meshes come from `eye-glow-nif.py`, and the cook's own face was within 0.1 of the male measurements. Sane eyes: `0242A0`.
- **Starting by walking near:** a trigger box wakes the quest script, which polls distance, floor and combat (`18-cellar-vision.ps1`).
- A man busy at a wall: `_00E_IdleExamineWall 141D7C` (28 s). Knocking: `IdleMT_DoorBang 0ABEF2`. `DRSLocked` is a silent placeholder.
- **Play no idle on a ghost that must walk next:** after `_00E_IdleExamineWall`, and again after the short `IdleActivatePickUp`, he ignored his walking
  package for the rest of the scene (2026-12-26). Log his distance to the goal and `GetCurrentPackage()` a second after sending him.
- `MoveTo` each ghost to its mark before `Enable`: one turned up outdoors.
- **A door the script shuts can push the player out of the room** (the bathhouse, 2026-12-27). Move the player well clear of its swing first. There the user
  wanted them set down behind the ghosts and held: the one vision where the player cannot walk.
- **A room without a navmesh carries its ghosts off:** the engine moved both to the nearest one, 1,800 units away (the Warden's tower, 2026-12-26).
  `21-warden-vision.ps1` answers with a DoNothing package and `Pin()`/`Hold()` in `_TWW_WardenVision.psc` (held in game the same day). Look for the navmesh before pitching any walking.
- **Put marks on open floor.** A chair 45 units off pushed a ghost off his. A navmesh point is not enough: look for furniture round it.
- **A walk needs a safety net:** a second after sending him, compare his distance; if he has not moved, `MoveTo(himself)` and `EvaluatePackage()`; as a last
  resort fade him out and in at the goal. The user sees that as a teleport, so it is a sign that something is still wrong.
- **A marker moved by script stays moved in that save**, whatever the plugin says later. Set it from script at the start while tuning.
  It can hold for refs the script never moved, too: the tower's kept the first build's places (2026-12-26), so check the log's coordinates against the
  plugin's before believing a test, or what the user approves is not what a new game shows.

**Music, and an ending without a killing** (the last song, `19-song-vision.ps1`, verified in game 2026-12-26):

- **Let the player put the pieces together** (user): the killing, its sounds and the cut to black were all cut. It ends about two seconds after his unanswered
  question. The bodies in the room tell the rest. Offer this ending first; a killing on screen is the exception.
- **The first vision on the quest's way has to introduce the Madness by itself.** Work out which one the player meets first, from the doors and the markers.
- **A song sets the length.** Add up the lines (fuz lengths + 0.5 s each) and the pauses first, then cut the song to end just after them. Loud (0.8) in the pauses, 0.45 under speech.
- **No dead air:** the line after the music comes about half a second after it is still. Two seconds was "a bit of a gap" (user).
- **Which songs there are:** `E - Sounds.bsa` `sound\fx\enderal\bards\` (instrumentals), and sung ones as voice files in `L - Voices.bsa` (`barddialog_*`, topic `BardDialogueShared`).
  The songs' names are in the `BardDialogue_Song*` topics. A Koppophon is Enderal's gramophone.
- **Use a song from the game's archive, unedited:** a `SoundMarkers` record pointing at SureAI's own descriptor, so the mod ships no music (19). A script can fade or stop it, not slow it: time the scene to its natural end.
- **An instrumental of a sung one** (Demucs, `19a-winter-sky.py` in commit 5f19799e) is SureAI's music, edited: it needs their consent before a release. The last song used one until 2026-12-28.
- **A new sound:** copy a `SoundDescriptors` record, point it at `data\sound\FX\MasterTomes\...wav` (mono), and add a `SoundMarkers` record. The vision effect mutes footsteps only.
- **Someone seated:** a persistent twin of the monastery's bench or chair, swapped in for the vision (a package cannot name their temporary ref), and the Abbot's sit package.
- **A body whose NPC has no voice type** (`03FCB5`): override that NPC with a `Voice:` and nothing else, as the ghost takes it from the template.
- **Take the voice type from the WINNING record.** FS overrides some base NPCs: the jail prisoner `15035C` has `02E9A1` there, not the base's `14CE4F`, and the man
  was silent in game with every other check passing (The Hollow Man, 2026-12-27). A Traits template follows the winner.
- **A wounded man sitting on the floor:** `IdleWounded_01 0B8F19` (leaning back, one knee up), `_03 0B8F1B` (upright, head bowed); `_02` lies down. PyNifly imports `.hkx`, so a pose
  can be looked at in Blender before it is tried in game.
  `PlayIdle` returning True is not enough: give him a DoNothing package and `Pin()` him (position, restrained, `SetVehicle` a marker) BEFORE the pose, or he stands up again.
  Check it by the height of `NPC Head [Head]` over his Z (`KeepSitting()` in `_THM_Visions.psc`).
- **Two bodies on one NPC base have one face.** Give the second ghost another face and voice, and say so to the user.
- **A small effect mesh of our own** (`eye-glow-nif.py`): PyNifly cannot write the `AttachT` tag that hangs an effect on the head, so the script writes the bytes; load it back with PyNifly to check.

## 6. Check, deploy, test

1. `mod-test-loop` for the build. **Read the compiler's result before building**: a failed compile leaves
   the old `.pex`, and the build ships it without complaint (it happened here). `cmp` the deployed one.
2. Placement: `py -I .claude/skills/enderal-vision/scripts/render-with-ours.py <their cell yaml>
   <our cell yaml> <outdir> "<ghost FormKey>"`.
3. Add new overrides to the lists in `verify-tww.ps1`.
4. Tell the user: `coc <cell>`, **save before touching the trigger** (it plays once), reuse that save for
   every round, restart the game after a deploy, and `enableplayercontrols` if they are left stuck.
5. Ask about: eyes, idles, walk, fall, the swap to the corpse, loudness, and how long the ending drags.
   Read the log (`papyrus-log.ps1 -Tag TwwVision -ScriptPrefix _TWW_`) before changing anything.
