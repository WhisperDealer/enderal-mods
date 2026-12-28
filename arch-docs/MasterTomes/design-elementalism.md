# The Writing on the Wall — Elementalism design

The **Elementalism** discipline of **Master Tomes** (see [`README.md`](README.md)). Jira epic
**WD-113**. Plugin `Master Tomes - The Writing on the Wall.esp` (ESL), source in `src/WritingOnTheWall/`, FormID block `D60–FFF`. (One plugin with Light Magic, `Master Tomes.esp`, until 2026-12-27; then *The Silent Cloister*, prefix `_TSC_`, until it was renamed later that day.)

Written 2026-12-19. Facts marked **[read]** were read from the serialized trees; **[agent]**
were reported by a research agent from the same trees and not re-checked by hand. **State:**
several versions were built, and the user has played the quest through stage 26 (journal, chapel
key and its marker, the Abbot and his marker, his key). The version under "As built" adds
round 5 of 2026-12-20: the monastery's key order is changed so that the Ancient Chamber comes
last, Maren copies the wall because she takes it for a cure for the Red Madness, and Talia
finds that it is none. Round 5 is built and deployed and **has not been seen in game yet**.

## Premise

**Talia Flamedrink**, an Apothecarius who works in the Sun Temple's alchemy shop, becomes the
Elementalism master. Her sister Maren is a novice at the League's monastery in the Frostcliff
Mountains and has not written in three moons. After the player has brought the Black Stone back
from Adila (MQ11b), Talia walks up to them and asks them to go and find her. The monastery is
the one added by **EAM SE - Enderal Apothecarii Monastery** (Nexus Enderal SE mod 34, v1.5.2),
which is a required master.

In the dormitory the player finds the journal Maren left: the Abbot has shut himself in the chapel
with the key to the Dock Tower, and she has gone down to the docks another way. Past the Abbot,
or round him, the player finds Maren dead in the dock storage with an unsent letter. She and
Adila Dal'Varek had been copying an inscription in ruins under the monastery, older than the
Pyreans, and she asks whoever finds the letter to finish the copy. The player takes a rubbing of the broken wall
and finds the tablet that completes it. Maren believed the wall records a cure for the Red Madness. Talia
reads it: the "cure" was only burning the afflicted, which the Order does already. But the wall
also records how that earlier people shaped fire, frost and lightning, and from that she
produces Master-tier Elementalism, and from then on sells it.

## Decided (user, 2026-12-19)

| Decision | Detail |
|---|---|
| The master is **Talia Flamedrink** | Existing NPC. She is revoiced, and keeps her present lines until the player joins the Order |
| New dialogue opens **after induction** | Same gate as Adrian: `GetStage MQ06 >= 52` |
| The quest opens **after MQ11b**, "All the Dead Souls" | She **force-greets** the player in her shop and asks them to find her sister (user, round 3) |
| **EAM is a hard dependency** | The Writing on the Wall masters it; Sunfire's Light does not |
| Hooks to use | The word wall as the source; the frost-breathing Lost One as the proof; Adila's trail as the route down (now through Maren's letter: the two novices worked together) |
| **Dal'Ran gets no new lines, and his note no part** | Round 2 made "Dal'Ran's Note" the turning point; round 3 dropped it. EAM's book is no longer overridden |
| **The dead Apothecarius with Talia's face is her sister Maren** | Finding her is the quest. Her letter sends the player to the ruins (user, round 3) |
| **Reward: one Master tome, chosen by element** | Fire, frost or lightning (user, round 2) |
| **Her two Hellos keep their text exactly** | Revoiced only (user, round 2) |
| Hooks not used | The three-element hand-in, restoring the cut Firestorm tome, a new vault |
| The dragon material belongs to **another cycle**, not to Elder Scrolls lore | See "Lore" |

## Ground truth

### Talia [agent, record fields re-read]

- NPC `_00E_Suntemple_TaliaFlammentrunk 0F770C:Skyrim.esm`. Female, Aeterna, level 30, not
  Unique. Voice `VT_Female_Noblewoman01 1485C4`. Skills: Restoration 82, Destruction 66.
- **Nothing overrides her**: not FS, not EGO, no plugin in `reference/mods/`. No quest, script,
  book or dialogue line names her.
- Ref `0F83F2`, persistent, in `SuntempleAlchemy 0BCB8D`. No enable parent.
- Routine: work at the alchemy table `0F83FE` 7:00–20:00, bath house 13:00–15:00, a chair in the
  shop 20:00–24:00, bed 0:00–8:00.
- **Everything she says today reaches her through the voice faction
  `IsVoiceActorGenericFemaleNoblewoman01 1485C9`**, 13 lines in all:
  - Hello (2): "An Outlander... What are you doing in this part of the city? Shouldn't you
    be... I don't know somewhere else?" and "Keep walking."
  - Trespass (1), NoticeCorpse (1), Assault (1), and 8 combat grunts (Attack, Hit, Death).
  - No Idle and no Goodbye lines.
- Two ambient noblewoman conversations pick their speaker by voice type `1485C4`. One needs the
  player in `CapitalCityMalphasTemple`; the other needs a `VT_Male_Citizen03` partner.
- She is in `SuntempleAlchemyFaction 0F76C8`, which is a Vendor faction (chest `11804F`), but
  the shop's barter topic is conditioned on Torius alone. She sells nothing today.
- **Torius** (`0F7707`) says "My companion and I work together with the arcanists here". The
  German and Polish are feminine. She is never named, so "his partner" is an inference.
- **At the purge:** her top package moves her to `NPCContainer` from MQ17 stage 95, and her ref
  is the third entry of `MQ17_KeepersToDisable`, disabled at stage 105. There is no dead copy
  of her. Nothing needs adding for the purge.

### The monastery mod [read]

- `HEDR` 1.70; masters `Skyrim.esm`, `Update.esm`, `Enderal - Forgotten Stories.esm`. Serialized
  to `reference/mods/EAM/esp`. Spriggit's round-trip check failed on it and the cause was not
  looked into; the tree is complete for lookup.
- It has **no quests and no dialogue**. Its story is told by 19 books and notes.
- (In EAM; since 2026-12-24 this plugin disables it there, ref `042F47`, and Talia gives the key at stage 10.) The main gate key `EAM_maingate 042F45` lies in `MQ11AdilasCave`, which is why MQ11b is the
  natural gate.
- The story in the notes: the Order asked the League to cure the Red Madness; the Abbot took in
  live subjects; a snowstorm sealed the monastery; everyone went mad or died. Adila Dal'Varek
  was a novice there, studied Elementalism, and was led into the ruins by the Black Stone.
- **Magister Dal'Ran** (`0A2291`, ref `0A2292`) lies dead in the Dock Storage `EAMdockshop` with
  one dead Novice (all three NPC refs there carry `StartsDead`). His note says he fled to
  the dock tower when the others went mad.
- A dead "Apothecarius" in the Dock Storage (`0A228A`, ref `0A228B`) is a copy of **Talia's
  face** with different hair [agent].

### The ruins [read]

| What | Where | FormKey |
|---|---|---|
| Broken word wall | Ancient Chamber `EAMritual 063AF7`, at 11472, 490, 2967 | ref `08C8BC`, base `096F60` |
| 9 metal dragon statues, Hall of Stories murals | Ancient Chamber | — |
| Adila's "Scribbled Note" ("even older than the ones of the pyreans") | Ancient Chamber | ref `0BA76C` |
| Blood fountain, gives the Twin Eventuality perk | Ancient Chamber | ref `0A60C1` |
| **Ancient Lost One**, level 30, with a dragon's Frost Breath shout | Dock Tower `EAMlongtower 0647F3`, at 4765, 79, -2532 | ref `0895F3`, base `0895F2` |
| "Ancient Note" ("part pyrean, part of an even older language") | Dock Tower, about 350 units from the Lost One | ref `0A6D58` |
| Ruined dragon priest mask altar, Pyrean statue pieces | Dock Tower | — |

The mod's enemies are level 25–35 by its own description.

### Enderal's own lore [agent]

- **Dragons are a legend of exactly these mountains.** Load screen `_00E_CreatureDragons
  10C61B`: "According to legend, gigantic lizard-like creatures, called "dragons" in the
  vernacular, linger in the Frostcliff Mountains."
- A wanderer's tale (`031C75`) repeats a rumour that a fire-breather "has learned fire-breathing
  from dragons".
- One living dragon exists in the game (Dragon Aerie, Western Cliff), and the High Ones raise an
  undead one in MQ16.
- **No Enderal text connects dragons to a civilisation, a cult or magic, and none mentions word
  walls.** That part is ours to write.
- **Earlier cycles are well attested.** Tealor: "there were many civilizations before us, and
  before the Pyreans. Maybe hundreds, maybe thousands." The Black Guardian names two, the
  Acarians and the Moon-Skinned People, and says nothing more about either.
- FS already has a temple "that existed long before the Pyreans" in the Frostcliff Mountains
  (FS_NQR05). So a pre-Pyrean ruin there has a precedent.
- **Elementalism**, from `_00E_BookMagicDisciplinesElementarism 044DEB`: the mage "makes an
  eventuality come true in which the air's temperature around their hand is increased
  substantially, to the point of igniting". It "draws exclusively from the environment".
- The League: "Our monastery is far to the north, in the Frostcliff Mountains. However, you
  won't be able to reach it at the moment due to the heavy snowfall." (Torius, info `14CAAA`).
  Another line calls it "the cloister of the League up north", "snowed in for moons now".
- Enderal never mentions an abbot of the Apothecarii. The Abbot is EAM's.
- "Kalpa", "Black Star" and "the goddess" in EAM's notes are EAM's words, not Enderal's.

### Enderal's Master Elementalism tomes [read]

Eleven books teach a spell tagged `DestructionMaster100 0C44C2`: Fire Cloak (`_50E_`), Winter
Skin (`_50E_`), Firebolt, Ice Spike and Blazing Spark (`_48E_`), and Fireball, Chain Lightning
and Frostwind at two ranks each (`_44E_`, `_54E_`).

## Visions of the monastery's last days

Started 2026-12-26 at the user's request: the monastery's descent into madness, shown as echoes of
the past like those in "The Voice from the Water" (`NQ15`) and "Fleshless" (`MQ17`). **State: the
first one works in game, start to finish [verified in game 2026-12-26].** Generator `13-visions.ps1` (after 09).

- **The effect is SureAI's**, one call: `_00E_PlayerFunctions.GetVisionControl()
  .VisionEffectNoTimestop(<FormList of ghosts>)`, ended by `VisionEffectNoTimestopStop`. It does
  the colours, particles, drone, silence and the ghosts' glow. It does not lock the player, and its
  Stop sets the listed actors back to full alpha and moves the player to where the vision began
  unless the third argument is True.
- **The Arcanist** (Warmth Room, `EAMwarmthroom 002F9F`; user's choices: he poisoned himself; it
  starts on touching his body; voice Otto). An Order mage counts the firewood to prove his mind is
  his own, loses count, stops being afraid, and drinks. EAM's props carry it: the empty poison
  bottle on the table, the firewood, the burnt-out fires (lit again during the vision).
- **How:** `_TWW_ArcanistBody` on EAM's NPC `0BE5E0` (already overridden by 09) blocks the first
  activation and starts `_TWW_ArcanistVision` on the quest `_TWW_MonasteryVisions`. A quest of its
  own, so saves that already run The Writing on the Wall are untouched. It plays once, not in combat.
- **Round 2 (user, 2026-12-26):** line 2 is now about the Abbot; he looked at the player while
  speaking, because `Say()` turns the speaker's head, so the script sets `SetLookAt` again after each
  line has begun and uses SureAI's `StopRandomHeadTracking`; and he walks to where his corpse lies on
  "Now I only want to open the door". The corpse is invisible during the vision and fades in as the
  ghost fades out. The script reads the corpse's head and feet with SKSE's `NetImmerse` (EAM's ragdoll
  data gives joints, not positions) and moves the ghost's marker there, turned along the body.

- **The cook and the Quartermaster** (kitchen, `EAMkitchen 0022B0`; the user's story and voices,
  2026-12-26: Father Christmas and Declan Sage, German accent asked for in the direction). The
  Quartermaster blames the cook for the food shortage and tells him to find more meat; the Red Madness
  takes the cook; cut to black on the Quartermaster's half-finished sentence; the cook is stirring
  again, with a leg and a hand in the pot. **State: works in game, start to finish [verified in game 2026-12-26].**
  Generator `14-kitchen-vision.ps1` (after 13), quest `_TWW_KitchenVision`.
  - *EAM's:* the living "Mad Cook" `03FCA8`, the pot `003DD6` with the leg `04EB1D` and hand `04EB1F` in
    it, and the Abbot's note that the cook feared for the winter's food. *Ours:* the blame and the
    murder. The Quartermaster is named once in EAM, in the Abbot's note about Adila (`01D7D3`).
  - *Trigger:* the cooking pot `003DD6` on the front of the hearth, once the Mad Cook is dead: an
    invisible activator of ours over it. A script on EAM's own ref worked in old saves, but in a new game
    the pot itself was missing (user, 2026-12-26). (`03194A`, in the big fireplace, is an
    ordinary cooking pot, and was mistaken for it in the first test.)
  - *Tuned with the user the same day:* the player walks freely, with no fade and no
    move at the start, and is put back where he touched the pot at the end, as in SureAI's visions; both men look at a marker in the pot (`E23`), because the pot's own origin is on the floor;
    the cook is after the Quartermaster before he has finished "Yes, of course", and the Quartermaster
    turns wherever he has got to, instead of waiting at the door; the killing is a paired kill move, the
    picture goes black 0.2 s after the blade lands, and the butchery is only heard.
  - *Voices:* both ghosts take a face from somebody else's NPC, and the voice type with it, so the
    recordings are filed under `VT_Male_Brigand01` and `VT_Male_Nobleman01`.
  - *The living Mad Cook* (user, 2026-12-26, verified in game): ten lines, grunts included, of his own in the
    vision's voice, from a dialogue quest at priority 100 (`15-mad-cook.ps1`), conditioned on EAM's NPC.
    EAM gave him none, and he fails nearly every condition of SureAI's bandit lines.
- **The Abbot and the Quartermaster** (the Abbot's room, `EAMabbotroom 0022FD`; the user's idea and voices, 2026-12-26:
  Clyde for the Abbot, Declan Sage again for the Quartermaster). At supper, before the kitchen murder, the Abbot
  talks himself into searching Adila's room. **State: works in game, start to finish [verified in game 2026-12-26].** Generator
  `16-abbot-vision.ps1` (after 14, and again after every run of 09, which writes that cell), quest `_TWW_AbbotVision`.
  - *EAM's:* the Abbot's note about her (`01D7D3`): no Arcane Fever, the ambrosia accounts in order, "I need to look
    for clues in her room". *Ours:* the conversation, and the Quartermaster speaking up for her.
  - *Trigger:* an invisible activator over the note `01D7D4` in the loft, once the Mad Magister `03FCB2` is dead.
  - *Seats:* the two noble chairs at the round table are statics, pushed in too far to sit at, so the script swaps them
    for two real ones drawn back 26 units while the vision lasts.
- **The Abbot's change** (`EAMchapel 00145F`; the user's lines, 2026-12-26: Clyde for the Abbot, Otto again for the
  Magister). A Magister begs him to let them leave; he turns into what the player has just killed, and burns them.
  **State: works in game, start to finish [verified in game 2026-12-26].** Generator `17-chapel-vision.ps1` (after 16, and after every run
  of 09, which writes that cell), quest `_TWW_ChapelVision`.
- **The three at the cabinet** (dormitory cellar, `EAMdormitory 00220A`; the user's story and voices, 2026-12-26: Ava for the
  jealous novice, Mark for the one who saw Adila, Otto for the Apothecarius). Survivors try the locked secret cabinet; the
  novice Adila never confided in turns on the one who saw her use it. **State: works in game, start to finish [verified in game 2026-12-26].** Generator
  `18-cellar-vision.ps1` (after 17, and after every run of 09, which writes that cell), quest `_TWW_CellarVision`.
  - *EAM's:* the bodies `03FCBD` (a novice on the possessed base, with a dagger), `03FCBC`, `03FCBF`, their three bedrolls and
    the barricade. *Ours:* the conversation, her two years beside Adila, and who killed whom.
  - *Trigger:* a box around the bodies wakes the quest script, which starts within 280 units, out of combat, on the
    cellar's floor. The user wants no wait for Maren's journal.
  - *Eyes:* her head has possessed eyes, so `SetEyeTexture` gives her sane ones until she turns, as SureAI does in MQ14.
    When she turns, a red light in each eye shows it (`20-mad-eyes.ps1`, verified in game 2026-12-26: the texture alone could not be seen). Nothing
    else marks her: the user had the red glow on her body removed.
  - *EAM's:* the heap of burnt and frozen bodies beside the pulpit, and Maren's journal (ours): those who went in after
    him did not come out. *Ours:* that the stone still speaks to him, and the change itself.
  - *Trigger:* no record. The quest script listens for the container menu closing in the chapel (SKSE) with the Dock
    Tower Key held and the Abbot dead, so a save that took the key earlier gets it from any body or chest there.
  - *The change:* a braced-pain idle and SureAI's red possession shader on the man; the monster's ghost fades in a step
    behind him as he fades out, and he speaks the last line unseen. The five bodies come back during the black. The black ends the vision: the light returns on the present (user).
- **The last song** (the dormitory's fireside room, `EAMdormitory 00220A`; the user's pick and voices, 2026-12-26: Christopher for the
  Apothecarius, Lily Wolff in her own American accent for the novice). He plays the Koppophon so that she need not hear the yard; when it runs
  down he has his back to her. Likely the first vision on the quest's way. It ends on his unanswered "...Child?" and her red eyes: no killing is shown or heard (user). **State: works in game, start to finish, red eyes included [verified in game 2026-12-26].** Generator
  `19-song-vision.ps1` (after 18, and after every run of 09), quest `_TWW_SongVision`.
  - *EAM's:* the bodies `03FCB6` and `03FCB7` (possessed), the dead hearth, the Koppophon `037283`. *Ours:* Henrik, her mother, the lit fire.
  - *Her face:* her body is the cellar novice's NPC (`02E614`), so the ghost borrows SureAI's training novice `1496F2`. EAM's `03FCB5` gains a voice type.
  - *The song:* SureAI's instrumental "Song of the Last Sunset" (`1495AB`; user, 2026-12-28), played from the game's own archive, so the mod ships
    no music. The scene is timed to its natural end: her eyes turn at 48 s, he asks at 52.8 s. It replaced an edited "Song of the Winter Sky",
    which could not be released without SureAI's consent; her line 4 lost "The Winter Sky." with it. **This version works in game [verified in game 2026-12-28].**
- **Warm** (the Myrad Warden's tower, exterior cell `EAMexstudy 11A53F`; the user's pick and voices, 2026-12-26: Adam for the Warden with a German
  cue, Ellen, who is German, for his lover). In the storm, after the Myrad was killed, she warms him with her magic (a glow, no flame to see: user); the Red Madness takes her over
  the winters the monastery left her outside, and he sees it and stays. **State: works in game, start to finish, in a new game too [verified in game 2026-12-26].**
  Generator `21-warden-vision.ps1` (after 20, and after every run of 07, which writes the Vyn record), quest `_TWW_WardenVision`.
  - *EAM's:* his diary `0271FB` (he turned down a bed and likes his little tower), the table for two, the burnt couple `020BE9`, and "even the
    Myrad was killed in the chaos" (`02B323`). *Ours:* the fight over the saddle, that the bed was offered to him alone, and her: a wild mage, never said.
  - *Trigger:* no record. The quest script listens for the book menu closing in the tower's room (SKSE).
  - *An exterior:* our refs are persistent, in Vyn's persistent cell `001D40`. The room has no navmesh: the engine
    carried both ghosts 1,800 units off to the nearest one **[seen in the log 2026-12-26]**, so the script pins them and checks before each line. `SkyrimStormSnow` is forced for the vision.
  - *Pose* (user): sitting face to face by where the bodies lie, in SureAI's wounded poses: hers `IdleWounded_01` (the Cleansing's), his `IdleWounded_03`. No hug.
- **Ten Steps** (the locked steam bath, `EAMbathhouse 00671D`; the user's pick and voices, 2026-12-27: Mark, Natural Conversations, with a German cue
  for him, Ava for her, Zara with the German setting for her sister). A couple hears the madness break out through a shut door. They leave her sister
  outside, hear the big bath nailed shut and burned, and never dare the ten steps to their clothes. **State: works in game, in a new game too [verified in game 2026-12-27].**
  Generator `22-bathhouse-vision.ps1` (after 22a), quest `_TWW_BathVision`.
  - *EAM's:* the bodies `027F66` and `027F68`, their clothes across the corridor, the big bath's door boarded from the corridor side, the oil barrel and
    burnt bodies in it, and the dead woman `051CF8`, who has nearly the same face. *Ours:* that she is the sister, the conversation, and that the couple froze (never said).
  - *Trigger:* a box over the room; the script sets the player down behind the couple, facing the door, unable to walk (user,
    2026-12-27: the closing door had pushed them out of the room). Everything outside is only heard. The sister is an unseen ghost in the
    corridor, so that her lines have a subtitle; her takes are muffled before conversion.
  - *Fists on the door:* `22a-door-fists.py` makes them. The wav SureAI's knock `1067E5` names was not found in the archives.
- **Letters Home** (upstairs in the Administration, `EAMsmallhouse2 00C194`; the user's pick and voices, 2026-12-27: Otto for him, Ellen, German, for her). Before the
  outbreak he writes to the families of patients who died, reading aloud, while she cooks. He turns as he reads; one letter is his own; every page is blank. He gets up
  and kills her where her body lies, tells it to wait, and goes down for more paper to where his own lies (user, 2026-12-27: her waiting while he went down and came back was "dumb"). **State: works in game, approved by the user [2026-12-27].** Generator `23-letters-vision.ps1` (after 22), quest `_TWW_LettersVision`.
  - *EAM's:* the bodies `03FCD6` (upstairs) and `03FCD4` (downstairs, a Mad Apothecarius), the four blank sheets, the steaming pot, his overturned chair; patients from Duneville and
    Riverville, and an Apothecarius killed by one who broke loose (`02B328`). *Ours:* the names, the letters, and that he was there when Brandt died.
  - *Trigger:* a box over the hearth. *Seats:* SureAI's writing chair that can talk (`139DF8`) and an invisible cooking pot, only while it lasts.
  - *Walking:* the navmesh joins both floors by the stairs, but the three offices have none, so he heads for the hall outside his own.
- **Beneath Us** (the Curarium, `EAMstudyroom 002FD1`; the user's story and voices, 2026-12-27: Clyde, Declan Sage and Otto). Long before the outbreak the Abbot, the
  Quartermaster and a Magister (the chapel's) look up at a frozen Pyrean brought up from the ruins; the writing round it records the Red Madness. Adila listens at the entrance, is
  seen, and runs; the Abbot, still kind, will speak with her. **State: works in game, start to finish [verified in game 2026-12-27].** Generator `24-pyrean-vision.ps1` (after 17), quest `_TWW_PyreanVision`.
  - *EAM's:* the ice `02250F`, a static: `_00E_MQ07a_Oetzi 0D02C4`, the frozen Pyrean of "The Word of the Dead" (not the artifact itself), and the ruins. *SureAI's:* the one in the
    Chronicum. *Ours:* that this one is a second, the writing and what it says, and that Adila first heard of the ruins here.
  - *Trigger:* an invisible, solid activator over the ice and one over the ledge's edge (the player's reach is 150), once the Grotesque Apothecarius `042F56` and the Lost One `04C590` are dead.
  - *Adila:* Traits from SureAI's `117930` in the Order's novice robe, no lines (her voice is an actor's). That face has the possessed eyes, so the script gives her sane ones.
  - The heaps of burnt bodies, the two shrouded ones and the two the player killed are hidden while it lasts.
- **The End of the Kalpa** (the old hall under the Dock Tower, `EAMlongtower 0647F3`; the user's story, 2026-12-27, with the three men and voices of "Beneath Us"). Before the outbreak they look at the
  throne with the dragon round it: the hall may be older than the Pyreans, who only found it, and its people worshipped dragons. The Magister reads "kalpa" and cannot translate it (it is what Enderal calls the
  Cycle; nobody in the scene knows). Something moves behind the throne, and the Abbot has the gates closed. **State: works in game, approved by the user [2026-12-27].** Generator `25-kalpa-vision.ps1` (after 24), quest `_TWW_KalpaVision`.
  - *EAM's:* the Ancient Note `0A6D58`, the throne, the dragon, the toy dragon on the altar, the closed gates and lost miners (`0A6D59`), and the Ancient Lost One, who is what moved. *Ours:* the talk, and the worship.
  - *Trigger:* no record: the script listens for the book menu closing at the altar, once the Lost One `0895F3` is dead, and ignores the hall's two spell books. A player in the men's way is set down before the altar.
  - The Dock Tower cell is overridden again, for our refs only; 09 no longer deletes that override.
- **My Sister Might** (Maren's room in the dormitory, `EAMdormitory 00220A`; the user's idea and lines, 2026-12-27: Otto for Dal'Ran, Talia's Lea for Maren). Dal'Ran knocks on the night of the
  outbreak and takes Maren down to the docks; she leaves the journal for her sister. Nobody is seen. **State: works in game [user, 2026-12-27].** Generator `26-maren-vision.ps1` (after 22, and after every run of 09), quest `_TWW_MarenVision`.
  - *Trigger:* `_TWW_MarenNote`, on the journal, wakes the quest when it is opened in the dormitory; it plays once the book is closed. Read elsewhere in the dormitory, the voices are set down near the player.
  - *No FormList is passed to the effect:* it would show the two unseen speakers at half alpha.
- **The Magister of "Beneath Us" and "The End of the Kalpa" is Dal'Ran** (user, 2026-12-27), with the face, leather and voice type of his body `0A2291`. The chapel's Magister dies there, so he is another man with a voice of his own: Jarnathan, American, with the German cue (user).
- **The Arcanist's vision** was changed the same day to match the kitchen's: the player walks freely and is
  put back beside the body at the end (verified in game).

## As built

### Quest flow

Title *The Writing on the Wall*; EditorID prefix `_TWW_`. Generators `08-talia-npc.ps1`,
`09-wall-quest.ps1`, `10-talia-voice-script.ps1`; checks in `verify-tww.ps1`.

| Stage | What happens |
|---|---|
| — | Before induction: her two Hellos, revoiced. After induction: "Who are you?", her shop, and "Tell me about your monastery." (until MQ11b is complete) |
| — | **Force greet.** Inducted and MQ11b complete: in her shop she walks up and speaks first. "What is it?" leads to "I'll find her." or "I can't promise that now." Afterwards the ordinary topic "You asked for my help." re-opens the same ask |
| 10 | "I'll find her." Objective: travel to the monastery (marker on EAM's map marker `0415E4`, and on the main gate `032677` itself once it is loaded; alias 0, moved by `CheckGate`). She gives the gate's key |
| 20 | The **main gate is unlocked** (user, 2026-12-26, **[verified in game 2026-12-26]**; it was "within 6000 units of that marker", which changed the objective in front of a locked gate), or the player is in a room inside the walls: "Search the dormitory for Talia's sister", marker on **Maren's Journal** on a table by a bed on the dormitory's ground floor |
| 22 | The player **reads or takes the journal**. (Her paper and charcoal come with her note since 2026-12-27.) "Find the key to the chapel": no marker (the journal says where) until the player enters the Abbot's Room, and then the marker is on the Chapel Key itself |
| 24 | The player **holds the Chapel Key** (EAM `02B330`, from the Abbot's Room), or stands in the chapel anyway. "Deal with the Abbot in the chapel", marker **on the Abbot himself** |
| 25 | **The Abbot is dead.** "Take the Dock Tower Key from the Abbot's body", marker on the body |
| 26 | The player **holds the Dock Tower Key** `06D586` (or already holds a piece of the work). Two objectives: "Go down the Dock Tower and find Maren", marker on the tower's door in the grounds until the player is in the tower, in the Dock Storage or out on the docks, then on her letter; and "Recover the missing piece from the Dock Tower", whose marker shows only inside the tower. **The inscription is not asked for yet** |
| 30 | The player **reads or takes the Unsent Letter** beside Maren's body in the Dock Storage, from any stage. The letter goes into the inventory, and so does **Maren's Key**, the key to the old way that her body carries. Now "Copy the inscription in the Ancient Chamber": marker on the door behind the dormitory's cabinet until the player is in the chamber, then on the wall |
| 40 | Letter found, rubbing held, tablet held, in any order: bring Maren's letter and her work to Talia |
| 42 | Hand-in: she takes the note, then the rubbing, and asks for a day (user, 2026-12-24). "Give Talia a day to read the inscription", no marker. The quest script notes the game time and checks it every 5 seconds until 24 game hours have passed |
| 44 | The day has passed: "Return to Talia Flamedrink". "Is it the cure?": it is not. In her shop only |
| 45–48 | "Stand back from the table.": she casts from the copy. A shorter version of Adrian's experiment |
| 50 | The player picks fire, frost or lightning and gets that Master tome; her shelf carries all eleven from then on. Quest complete, 300 experience |

**The monastery's key order, as this plugin makes it** (user, round 5; EAM's own order in
brackets). Four EAM records are overridden for it, each EAM's whole record with one change:

| Step | Where the key is | Override |
|---|---|---|
| Abbot's Room Key `02B32A` | the upper floor of the **Library**, where EAM's "Unknown Key" lay [EAM: on the dead Arcanist in the Warmth Room] | ref `043BE6` re-based from `043BE5` to `02B32A`; NPC `0BE5E0` (the Arcanist) loses the key, his only item |
| Chapel Key `02B330` | the Abbot's Room | none |
| Dock Tower Key `06D586` | the Abbot, in the Chapel (boss; NPC `042F5F`, ref `042F60`, temporary) | none. The Curarium's "Grotesque Apothecarius" `042F55` carries one too and is left as EAM has him |
| Maren's Key `043BE5` (EAM's "Unknown Key") | **Maren's body** in the Dock Storage [EAM: the Library] | NPC `0A228A` gains the key (the base is placed once, asserted); the key record is renamed |

That key opens the secret cabinet panel in the Dormitory's cellar (ref `0148CA`), behind which
the door `09223E` leads to the top of the Ancient Chamber (the wall). The panel is the chamber's
only entrance: its link to the Dock Tower and its door to the docks open from the chamber side
only (the coordinator read the gates and chains; the user confirmed the docks door in play). So
the path is one line: dormitory, Library, Abbot's Room, chapel, Dock Tower (the tablet lies
near the bottom, by the Ancient Lost One), docks and Maren, and then back up to the dormitory
and down the old way to the wall, leaving by the docks.

**Stage 30** comes as the cabinet panel `0148CA` is unlocked (user, 2026-12-27; it was the Year 3 diary behind it), checked every second in the dormitory.

**No short cuts (user, 2026-12-24).** What leads onward is not there before its turn:

| Short cut | Closed by |
|---|---|
| Adila's room before Maren's journal: the Abbot's Room Key lay there from the start | our key ref `D7D` is initially disabled; the quest script enables it at stage 22 |
| Abbot's Room: door `01130A` could be picked (Expert) from the courtyard, `00B516` had no lock | both need the Abbot's Room Key |
| Chapel: the upper doors `00F97B` and `00F97D` had no lock | both need the Chapel Key |
| The docks by water, straight to Maren's body | the Dock Storage's only door (`066EDE`/`066ED2`) needs the Dock Tower Key `06D586`. Her body `0A228B` is EAM's, untouched: hiding it behind an enable parent until stage 26 (2026-12-24 to 26) left it missing on the first visit and naked after a reload **[seen in game 2026-12-26]** |

EAM's boat needs nothing: the one near Ark (`09EFB0`) is initially disabled, and the trigger `09EFB1`
around the boat at the docks (`09EFAF`) enables it when the player first stands there.

Without the quest the main gate stays shut, and the Abbot's Room Key is not there and the Dock Storage is locked. With the quest, whoever has found Maren's letter is also given her key (taken from her
body if it is still there), so that stage 30 never asks for a wall the player cannot reach.

**No marker points where the player cannot go, or leaves the door to the engine.** A quest
target inside a cell with several doors is led to by whichever door the engine picks; in play
that sent the player behind the cabinet without a key, and to the docks instead of the tower.
So the middle of the quest has one moving target, alias 6, which `PointAlias6` in the quest
script re-points on every check (every 1 or 2 seconds in the monastery): nothing, the Chapel Key,
the chapel marker, the Abbot, the Dock Tower's outer door, Maren's letter, the door behind the
cabinet, the wall. The tablet has its own alias and a condition on the quest target (player in
`EAMlongtower`), the shape of SureAI's `CQC06`.

**The Abbot: his marker, his death, his key.** His ref (`042F60`) is EAM's and temporary, and it
is not overridden. The quest script looks him up on every check with
`Game.GetFormFromFile(0x042F60, "EAM SE - Enderal Apothecarii Monastery.esp")`; in the chapel the
check runs every second.

- *Marker.* Objectives 22, 24 and 25 all target alias 6, and the script (`PointAlias6`) decides
  on every check what it holds. At stage 22: nothing, so there is no marker, except while the
  player stands in the Abbot's Room `0022FD` with EAM's key ref `042F4A` still lying there, when
  it holds that key (checked every second in that room; leaving without the key empties it
  again; a key ref that cannot be found means no marker). At 24 and 25: in the record the alias holds an XMarker of
  ours (`D7C`, persistent) at his place in the chapel, so from the grounds the marker leads to
  the chapel. Once the player is inside, the script finds him and calls `ForceRefTo`, and the
  marker sits on the man, then on his body. The alternative, overriding EAM's ref as persistent
  so that an alias could be forced to it in the record, was rejected: it moves another mod's
  ref between record groups for every user, and a quest already running in a save could not
  have used the new alias anyway. `GetAlias(6)` works on any save that has the quest.
- *Death* (stage 25): the lookup says dead or disabled, or returns nothing on two checks in a
  row while the player stands in the chapel (a corpse that was cleaned up). In the test of
  2026-12-19 the lookup did find him in the chapel: the log has no "not there" line.
- *Key* (stage 26): the player holds the Dock Tower Key. It is a separate sign, because the key
  is not his alone: the Curarium's "Grotesque Apothecarius" (`042F55`) carries one too. A
  player who got it there has an open tower and a live Abbot; stages 24 and 25 are then
  skipped and their objectives withdrawn, and killing him later changes nothing.

**Order does not matter.** `Progress()` computes the furthest stage earned from seven facts
(journal found, chapel key held, in the chapel, Abbot dead, tower key held, letter found, pieces
held; the key order above now makes most out-of-order play impossible, but the logic does not rely on that) and jumps there; `ShowStage()` ticks what was done and withdraws what was gone round, and
never re-shows either. Orders checked by hand against the script, each ending at 40 with nothing
left open:

| Order | What happens |
|---|---|
| journal, Library key, chapel key, Abbot, his key, tablet, letter, wall | 20, 22, 24, 25, 26, 30, 40; everything ticked |
| tablet taken on the way down, before the letter | ticked at 26; at 30 only the inscription is left |
| letter found, tablet missed | 30 with both the inscription and the tablet open; the tablet's marker shows again inside the tower (reachable from the docks) |
| tower key from the other corpse, Abbot alive | 24 → 26; "deal with the Abbot" withdrawn |
| journal never read (straight to the Library, and on) | stays 20 until the letter, then 20 → 30; "search the dormitory" withdrawn; Maren's key is handed over, the wall works without the paper |
| everything done, and then the journal | already 40: nothing reopens, no paper is handed out |
| wall reached before journal and letter (a save that already held EAM's Unknown Key) | refused ("nothing to copy them with"); works after either; a rubbing held early moves 22 → 26 and is ticked when 30 shows |
| letter read but Maren's body never looted | the key is taken from her body and given with the letter |
| journal or letter read, or keys taken, before the quest started | remembered, applied on the first check after "I'll find her." |

**The force greet** is SureAI's own archetype, read off the Duneville gate guard: package
`_00E_Duenenhaim_Guard_Entrance_Forcegreet 03672E` (template `ForceGreet 03C1C4`, no
`OwnerQuest`), conditioned on a Global; its topic `14C9EC` is the starting topic, without a
prompt, of a branch flagged `Blocking` (`14CF14`); the infos carry the same Global and
`IsInDialogueWithPlayer`, and a fragment sets the Global. Ours is `_TWW_TaliaForceGreet`
(third in her package list), Global `_TWW_TaliaAsked`, set as her opening line begins. The
package runs only when all of these hold: MQ06 >= 52 or `_TWW_DebugOrderMember`; MQ11b >= 250
or `_TWW_DebugMQ11bDone`; quest below stage 10; `_TWW_TaliaAsked` = 0; MQ17 not running; she is
in `SuntempleAlchemy` (so not in the bath house) and not asleep; the player is in that cell.
The trigger area is 800 units around her alchemy table.

Rules that keep the quest from breaking:

- **One function moves the quest, and only forward.** `Progress()` in `_TWW_WallCopyQuest`
  looks at what the player has done and holds. The two books, the wall and the tablet call it
  from their events, and the update calls it every 5 seconds from stage 10 to 39, so a lost
  event costs seconds.
- **Objectives of stages 20 to 40 are set by the quest script, not by stage fragments**
  (`ShowStage`). A fragment calling back into the script that is inside `SetStage` would wait
  on it. The update re-applies them, which also covers a stage set from the console.
- **The letter cannot be lost.** Its ref is held by a quest alias flagged `QuestObject`, so it
  cannot be dropped or sold. The hand-in clears the alias and then takes it.
- **The wall gives a rubbing once the journal or the letter is found**, with or without the paper. Before that it says
  there is nothing to copy it with.
- **The tablet is our own placed item, not loot on the Lost One** (his ref is not persistent).
  It is disabled until stage 10 and can be taken from then. It counts from stage 22.
- **Nobody is held up by a skipped step.** The letter moves the quest to 30 from any stage, so a
  player who never saw the journal still finishes (the wall then works without the paper).
- **A player who cleared the monastery before the quest**: a note or letter already read and an
  Abbot already killed are remembered by the quest script, which runs from game start, and
  applied once the quest begins. The tablet appears at stage 10.
- **The hand-in** needs both pieces and Talia inside her shop. A player who leaves half way is
  offered only what is left (the choices are told apart by whether the letter is still held).
- **Deadline: not built.** MQ14 stage 20 locks travel; the Light Magic quest has no deadline
  yet either.

### Lore

The builders are an unnamed people of an earlier cycle. They lived beside the dragons of the
Frostcliff Mountains and wrote down what a dragon does when it breathes. In Enderal's terms a
dragon does without thought what an elementalist does with effort: it makes real the
eventuality in which the air burns or freezes. The wall is their record of those eventualities.
The Ancient Lost One is one of them, and still breathes frost.

Talia does not name the people and does not claim certainty. She may quote "kalpa" as a word she
cannot translate. No Elder Scrolls term is used: no "Thu'um", "shout", "dragon priest" or
"draugr". In dialogue the wall is "the wall" or "the inscription".

### Talia's voice and lines

- A new VoiceType of her own, and out of faction `1485C9`. She then says only what this mod
  gives her, the way Adrian does.
- Re-recorded as her own: the 2 Hellos (shown only before induction), the trespass, corpse and
  assault lines, and the 8 grunts. Taking her out of the faction removes all 13, so all 13 need
  a replacement.
- New: greetings and idles after induction, the intro and League topics, the quest
  conversation, reminders per stage, the hand-in, the experiment and the reward.
- Leaving voice type `1485C4` also takes her out of the two ambient noblewoman conversations.

### Her day

She does not leave her shop (user, 2026-12-24). SureAI's schedule sent her to Ark's bath house from
13 to 15 o'clock (`SuntempleTaliaBadehaus13x2 0F775A`); that package is dropped from her record. She
works from 7 to 20, spends the evening upstairs, and sleeps in her own bed upstairs
(`0BD901`) from midnight to 7. Her shop trades from 8 to 20.

Her work (`0F7762`) is a patrol along linked refs, not a stand at the table. SureAI's round was table
`0F83FE`, enchanter `0BD8B0`, then a broom, a prayer and a bench in the temple outside, so she was
away from the shop, and from her quest dialogue, for much of the day **[seen in game 2026-12-26]**.
Our override of `0BD8B0` links it back to the table: table, enchanter, table.

### Her shop

Her own vendor faction, merchant chest and stock hook, with the eleven Master tomes in a
LeveledItem behind a Global that the reward line sets to 0, as for Adrian. Below Master she
sells Elementalism tomes by level from the start of the quest line.

### Her sister

Maren, Talia's younger sister, is a novice of the League. She leaves two things. **Maren's
Journal** (book `D7A`, ref `D7B`, persistent; it was "Maren's Note" in the build of 2026-12-20
and keeps the EditorID and script `_TWW_MarenNote`) lies on the thin table `01139A` by a bed on
the ground floor of the Dormitory `EAMdormitory`, at 2789, 745, 65: the end of the table that
EAM's lute and two sheets of blank paper leave free (the first placement lay under the lute's
end). The secret panel is two floors below. It has the journal model and handwritten font of
EAM's own diaries. It tells of her years there, of Adila and the wall, of the Abbot and the two
keys of the chapel. Her body is the corpse in the Dock
Storage `EAMdockshop` (ref `0A228B`, at -866, -202, 6), and the **Unsent Letter** lies on the
floor beside it (ref `D77`, persistent, at -895, -178, 0.5). Reading or taking the letter is
"finding her", and it is what Talia is given first at the hand-in. Her body carries **Maren's Key**, the key to the old
way behind the dormitory (the one change to the corpse's record; its name, "Apothecarius", is
left as EAM has it).

### Records and budget

- Masters in the built plugin: `Skyrim.esm`, `Enderal - Forgotten Stories.esm`, `EAM SE -
  Enderal Apothecarii Monastery.esp` (`Update.esm` is not declared; nothing references it).
- new placed refs: the wall activator, the tablet, the sister's journal and her letter. Each sits
  in an override of an EAM cell that carries only the cell header and our ref. In
  `SuntempleAlchemy`: her merchant chest and the two markers of the scene.
- Overrides of Enderal records: Talia's NPC record and the header of `SuntempleAlchemy`.
  **EAM records overridden, nine:** six cells (the headers of `EAMchapel`, `EAMritual`,
  `EAMlongtower`, `EAMdockshop`, `EAMdormitory`, each with only refs of ours; and `EAMsmallhouse1`,
  the Library, with EAM's one ref `043BE6` re-based), two NPCs (`0BE5E0`, `0A228A`) and one key
  (`043BE5`), the last four for the key order above. `verify-tww.ps1` fails on any other, and on
  any change to those four beyond the one intended. The quest names three more EAM records without touching them:
  the chapel cell `00145F`, the Dock Tower Key `06D586` and the chapel's outer door `00A80F`.
- FormIDs: `D60`–`DD3` in use, of which `D6D`, `DBE`, `DBF`, `DC2`, `DC3` are burned (records
  of the first version). `D7A`/`D7B` are Maren's Journal and its ref, `D7C` the marker at the Abbot's place. The table is in
  `src/WritingOnTheWall/tools/tww-common.ps1`.

## To verify before building

- MQ11b completes at **stage 250** **[read]**, so the gate is `GetStage MQ11b >= 250`. Still to
  check: that the player is free to travel between MQ11b and MQ12a.
- (Settled 2026-12-24) A player could miss the gate key in Adila's cave: Talia now gives it. Without
  her quest nobody can open the main gate.
- That EAM loads and its monastery is reachable on Enderal 2.1.4.4.
- An actor in two Vendor factions: which chest opens. Talia may have to leave `0F76C8`, which
  also owns the shop.

## Script (as built, 2026-12-19)

Talia's lines. "P:" is the player's prompt. The text is the user's; the generators hold it
verbatim and `src/WritingOnTheWall/VOICE-SCRIPT.md` is generated from the built records.

### Before induction (MQ06 below stage 52)

Her two existing Hellos, text unchanged:

- "An Outlander... What are you doing in this part of the city? Shouldn't you be... I don't know somewhere else?"
- "Keep walking."

Her crime and combat barks, text unchanged: "Hey, what are you doing in here? Get out of here,
right now, or I'll call the guards!", "By the righteous path... Guards!!!", "Ahhhh!", and the
eight grunts.

### After induction

Hellos:

- "Walk blessed, Prophet. Mind the retorts, they're hot."
- "If it's potions you want, Torius keeps the ledger. If it's fire, ask me."

Idles:

- "Hm. Too much glimmerdust again."
- "Three moons, and not one letter."

P: "Who are you?"

- "Talia Flamedrink, Apothecarius. I mend what the arcanists break, which is mostly themselves."
- "Before I came to Ark I taught Elementalism to the League's novices. Most of them thought fire was a toy."

P: "An Apothecarius who teaches Elementalism?"

- "Half of healing is heat and cold. You close a wound with one and slow a fever with the other."
- "The League has always kept elementalists. We just don't boast of it."

P: "What do you have for sale?" (opens her shop)

- "Tomes, mostly. Look for yourself."

P: "Tell me about your monastery." (until MQ11b is complete)

- "It stands at the northern end of the Frostcliff Mountains. A hard place, and a quiet one. My sister Maren is a novice there."
- "The road has been snowed in for moons, and the Myrad has stopped flying. Nobody here will admit that it worries them."

### The ask (inducted, MQ11b complete, quest not begun)

She walks up to the player in her shop and speaks first (once):

- "Prophet. A moment, please. I need your help, and I do not ask that lightly."

P: "What is it?" (after a decline or a walk-away, as an ordinary topic: "You asked for my help.")

- "My sister Maren is a novice at our monastery, in the north of the Frostcliff Mountains. I have not had a letter from her in three moons."
- "The road was snowed in, so I told myself that was the reason. Now the traders say it is open again, and still nothing comes down it."
- "Will you go there and find her for me?"

P: "I'll find her." (stage 10; she gives EAM's main gate key)

- "Thank you. She has my face and worse manners. You will know her."
- "Take this. It opens the main gate. I never gave it back when I stopped teaching there."
- "Walk blessed. And dress warmly."

P: "I can't promise that now."

- "Then I will ask again."

Hello while the player is away (stages 10 to 27):

- "Back already? It is a long road north. I can wait."

Hello once Maren is found and the copy is not made (stages 28 to 39):

- "You have news. I can see it. Finish what you must, and then tell me all of it."

### The hand-in (stage 40)

P: "I've been to the monastery."

- "You are back. And you are not smiling. Tell me plainly."

P: "Maren is dead. The Red Madness broke out during the storm. She wrote you this." (she takes the note)

- "Give it here."
- "'Do not be angry that I stayed.' Of course I am angry. I told her she would hate the cold, and she was happy there."
- "Thank you for bringing it. I would rather know."

P: "She thought the wall she was copying holds a cure for the Red Madness. I finished the copy." (she takes the rubbing; stage 42)

- "A cure. So that is why she stayed when she could have run."
- "Let me see. These are the signs from her margins. I asked about them in every letter, and she only ever told me to guess. So I did. I can read more of this than she knew."
- "But not at a glance. Give me a day. Maren would not forgive me if I did this badly."

Hello while she translates (stage 42, 24 game hours; her shop stays open):

- "Not yet. Some of these signs fight me. Come back when the day is out."

### A day later (stage 44)

- "There you are. I have read it. All of it."

P: "Is it the cure?"

- "No. Maren took this sign for mending. It means cleansing. They burned the afflicted, and when that was not enough, they burned the houses."
- "The Order does as much already. My sister died for something any Keeper could have told her."

P: "I'm sorry. Was it all for nothing?" (stage 45: she casts from the copy at her table)

- "No. The rest of the wall is not about the sick. It is how those people made fire, and frost, and lightning. They watched some beast breathe, and wrote down what the air did."
- "I wanted a witness before I tried it. Stand back from the table."

She speaks first after the cast (stage 48):

- "It works. Maren, you stubborn girl, it works."

P: "What will you do with it?"

- "Write it down, every line of it. She gave that wall everything she had, and I will not let it go back into the dark."
- "The first tome is yours. The others go on my shelf. Fire, frost or lightning?"

P: "Fire." / "Frost." / "Lightning." (gives the tome; stage 50)

- "Then take it. And mind where you point it."

Hello after the quest:

- "Walk blessed, my friend. I put Maren's name in the front of every copy."

### Written items

Everything from stage 20 on (journal, letter, Talia's hand-in, journal entries) is a draft of
2026-12-20 for the user to tweak.

**Maren's Journal** (on a table in the dormitory; about 300 words). Rewritten 2026-12-27 (user): it no longer says what she and Adila worked on; her note at the docks does. It rests on Adila's three diaries, the Abbot's Notes and the Novice Diary (Magister Dal'Ran, in leather and fur). Ours: the work, the stolen key, the three keys to the Dock Tower and who holds them. It ends BEFORE the outbreak, because she would not have sat down to write after it; the vision "My Sister Might" plays what came next. The Quartermaster's key cannot be found (user): the kitchen vision and the stew say why he is missing.

> My first spring here.
>
> Talia said I would hate the cold. I do. I like everything else. Adila Dal'Varek shares my table in the library. Everybody knows what happened to her family, and nobody says it to her face.
>
> My second winter.
>
> Adila showed me something tonight and made me swear to keep it. I will not write it down, not even here. We have begun to work on it together.
>
> Autumn.
>
> We work most nights now. Adila has changed. The Abbot took something of her father's, so she stole a key to his rooms and took it back. She keeps the key in her own room, and laughs when I tell her to get rid of it.
>
> First snow.
>
> Adila is gone. I will finish it without her.
>
> Second night of the snow.
>
> The storm has everyone uneasy. We can hear the sick over the wind, and nobody says aloud what we are all thinking: what if they get out?
>
> I have been asking how a person might leave. The Myrad cannot fly in this. The pass is snowed in. That leaves the docks, and no boat would last an hour in that sea.
>
> We could not even reach them. The Dock Tower is locked, and there are only three keys. The Abbot has one, but he never leaves the chapel now, and he keeps the door locked. There is a spare key to it in his rooms, not that I would dare. The Quartermaster has another, and he was not at dinner tonight. The cook says he went to look for meat. There was meat in the stew, the first in weeks.
>
> So that leaves Magister Dal'Ran. He wears furs to his lessons, and we all laugh at him. I will ask him in the morning.

**Note for Talia** (on her sister's body; EditorID `_TWW_UnsentLetter`):

> Talia,
>
> If anyone comes looking, I hope it is not you. But I know you, so I am keeping this on me.
>
> You were right about the cold and wrong about everything else. I was happy here.
>
> Magister Dal'Ran had a key to the Dock Tower, and he brought a few of us down. Not all of us reached the docks. He stopped answering me this morning, and it is very quiet now.
>
> You always asked about the signs in my letters. They come from a wall under the cloister. I think the people who carved it had the Red Madness too, and found a cure. I never finished the copy, and you could always read what I could not. The old way down starts in a secret room, in the cellar of the dormitory. I carry the key.
>
> Do not be angry that I stayed. I wanted to be the one who brought it to you.
>
> My fingers are too cold to go on. Walk blessed, big sister.
>
> Maren

**Scribbled Note** (EAM's `0BA76B`, on a shrine in the old halls of the Ancient Chamber's cell, past the fountain; Adila to Maren, who left it there):

> Maren,
>
> I am leaving tonight.
>
> The black stone led me here, and it has shown me what these people could do. They were older than the Pyreans, and stronger.
>
> Be careful of the red water. They called it the blood of the goddess. It wakes the magic in whoever drinks it, but it takes something in return, and I do not know that it ever stops taking. It is dangerous, and I will not risk my life on it. The stone is all I need.
>
> But you have no stone, and you could make use of the power here. Then come and find me. There are people who murder and sleep soundly, and nobody lifts a hand against them. Help me punish the wicked, Maren. They have earned it.
>
> I have put the old runes into our tongue for you:
>
> 'Drink the blood of the goddess to receive her blessing.'
>
> 'Pain and Exhaustion for an eternity'
>
> 'Creation from two dimensions'
>
> Adila

**Items:** "Maren's Journal", "Note for Talia", "Maren's Key" (EAM's "Unknown Key", renamed),
"Maren's Paper and Charcoal", "Rubbing of an Ancient Inscription", "Inscribed Tablet"; the wall
reads "Ancient Inscription" / "Take a rubbing".

**Objectives:** 10 "Travel to the monastery of the Apothecarii in the Frostcliff Mountains";
20 "Search the dormitory for Talia's sister"; 22 "Find the key to the chapel"; 24 "Deal with the
Abbot in the chapel"; 25 "Take the Dock Tower Key from the Abbot's body"; 26 "Go down the Dock
Tower and find Maren"; 30 "Copy the inscription in the Ancient Chamber"; 31 "Recover the missing
piece from the Dock Tower"; 40 "Bring Maren's note and her work to Talia Flamedrink"; 42 "Give Talia a day to read the inscription";
44 "Return to Talia Flamedrink"; 48 "Speak
to Talia Flamedrink".

**Journal:**

- 10: "Talia Flamedrink, an Apothecarius in the Sun Temple, has had no letter from her sister Maren in three moons. Maren is a novice at the League's monastery in the Frostcliff Mountains. Talia asked me to travel there and find her, and gave me a key to its main gate."
- 20: "The monastery is dead. Maren was a novice here, so I should search the dormitory for her."
- 22: "In the dormitory I found Maren's journal. She was working on something in secret with another novice, Adila Dal'Varek. When the storm came she meant to leave by the docks, but only three people have a key to the Dock Tower: the Abbot, who has locked himself in the chapel, the Quartermaster, who is missing, and a Magister Dal'Ran. A spare key to the chapel lies in the Abbot's rooms, and Adila kept a stolen key to those in her own room."
- 24: "I have the key to the chapel. The Abbot is in there, and he carries a key to the Dock Tower."
- 25: "The Abbot is dead. His key to the Dock Tower should be on his body."
- 26: "I have a key to the Dock Tower. If Maren got away, she went down to the docks. I should go down the tower and look for her."
- 28: "I found Maren dead in the dock storage. On her body were a note for her sister, paper and charcoal, and a key. In secret she had been copying a wall beneath the monastery, which she believed records a cure for the Red Madness, but she never finished it. The way down starts in a secret room in the dormitory. I should find it, finish the copy and take it to Talia."
- 40: "I have Maren's note and a rubbing of the inscription. She believed it holds a cure for the Red Madness. I should bring both to Talia in the Sun Temple."
- 42: "I gave Talia the note and the rubbing. She can read the signs, but she needs a day to do it properly."
- 44: "A day has passed. Talia should have finished reading the inscription."
- 50: "Talia read the inscription. The cure Maren hoped for was only fire: the old people burned their afflicted, as the Order does. But the wall also records how they shaped fire, frost and lightning, and from that Talia gave me a Master tome and now sells the others."
