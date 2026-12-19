# The Silent Cloister — Elementalism design

The **Elementalism** discipline of **Master Tomes** (see [`README.md`](README.md)). Jira epic
**WD-113**. Same plugin, `Master Tomes.esp` (ESL), FormID block `D60–FFF`.

Written 2026-12-19, reworked the same day after the user's first playthrough. Facts marked
**[read]** were read from the serialized trees; **[agent]** were reported by a research agent
from the same trees and not re-checked by hand. **State:** the first version (quest about the
silent monastery, Dal'Ran's note as the turning point) was built and played through once by the
user. The version described under "As built" (the quest is about finding her sister; force
greet; the ruins come out of the sister's letter) is built and deployed, and **has not been seen
in game yet**.

## Premise

**Talia Flamedrink**, an Apothecarius who works in the Sun Temple's alchemy shop, becomes the
Elementalism master. Her sister Maren is a novice at the League's monastery in the Frostcliff
Mountains and has not written in three moons. After the player has brought the Black Stone back
from Adila (MQ11b), Talia walks up to them and asks them to go and find her. The monastery is
the one added by **EAM SE - Enderal Apothecarii Monastery** (Nexus Enderal SE mod 34, v1.5.2),
which is a required master.

The player finds Maren dead in the dock storage with an unsent letter. She and Adila Dal'Varek
had been copying an inscription in ruins under the monastery, older than the Pyreans, and she
asks whoever finds the letter to finish the copy. The player takes a rubbing of the broken wall
and finds the tablet that completes it. Talia reads them as an earlier people's record of the
elements, written by a people who watched the dragons of these mountains. From that she
produces Master-tier Elementalism, and from then on sells it.

## Decided (user, 2026-12-19)

| Decision | Detail |
|---|---|
| The master is **Talia Flamedrink** | Existing NPC. She is revoiced, and keeps her present lines until the player joins the Order |
| New dialogue opens **after induction** | Same gate as Adrian: `GetStage MQ06 >= 52` |
| The quest opens **after MQ11b**, "All the Dead Souls" | She **force-greets** the player in her shop and asks them to find her sister (user, round 3) |
| **EAM is a hard dependency** | `Master Tomes.esp` masters it. No second plugin |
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
- The main gate key `EAM_maingate 042F45` lies in `MQ11AdilasCave`, which is why MQ11b is the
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

## As built

### Quest flow

Title *The Silent Cloister*; EditorID prefix `_TSC_`. Generators `08-talia-npc.ps1`,
`09-cloister-quest.ps1`, `10-talia-voice-script.ps1`; checks in `verify-tsc.ps1`.

| Stage | What happens |
|---|---|
| — | Before induction: her two Hellos, revoiced. After induction: "Who are you?", her shop, and "Tell me about your monastery." (until MQ11b is complete) |
| — | **Force greet.** Inducted and MQ11b complete: in her shop she walks up and speaks first. "What is it?" leads to "I'll find her." or "I can't promise that now." Afterwards the ordinary topic "You asked for my help." re-opens the same ask |
| 10 | "I'll find her." Objective: travel to the monastery (marker on EAM's map marker `0415E4`). She gives nothing |
| 20 | On arrival (within 6000 units of that marker): "Find Talia's sister Maren", marker on the Unsent Letter beside her body in the Dock Storage |
| 30 | The player **reads or takes the letter**. It goes into the inventory, Maren's paper and charcoal come with it, and two objectives open: copy the inscription in the Ancient Chamber (an activator laid over the wall), and find its missing part beneath the Dock Tower (a tablet on the altar by the Ancient Note, where the Ancient Lost One stands guard). At stage 10 this skips 20 |
| 40 | Rubbing and tablet held: bring Maren's letter and her work to Talia |
| 45–48 | Hand-in: she takes the letter, then both pieces, works at her table and casts. A shorter version of Adrian's experiment |
| 50 | "Did it work?": the player picks fire, frost or lightning and gets that Master tome; her shelf carries all eleven from then on. Quest complete, 300 experience |

**The force greet** is SureAI's own archetype, read off the Duneville gate guard: package
`_00E_Duenenhaim_Guard_Entrance_Forcegreet 03672E` (template `ForceGreet 03C1C4`, no
`OwnerQuest`), conditioned on a Global; its topic `14C9EC` is the starting topic, without a
prompt, of a branch flagged `Blocking` (`14CF14`); the infos carry the same Global and
`IsInDialogueWithPlayer`, and a fragment sets the Global. Ours is `_TSC_TaliaForceGreet`
(third in her package list), Global `_TSC_TaliaAsked`, set as her opening line begins. The
package runs only when all of these hold: MQ06 >= 52 or `_SFL_DebugOrderMember`; MQ11b >= 250
or `_TSC_DebugMQ11bDone`; quest below stage 10; `_TSC_TaliaAsked` = 0; MQ17 not running; she is
in `SuntempleAlchemy` (so not in the bath house) and not asleep; the player is in that cell.
The trigger area is 800 units around her alchemy table.

Rules that keep the quest from breaking:

- **The letter cannot be lost.** Its ref is held by a quest alias flagged `QuestObject`, so it
  cannot be dropped or sold. The hand-in clears the alias and then takes it.
- **The wall gives a rubbing from stage 30 on**, with or without the paper. Before that it says
  there is nothing to copy it with.
- **The tablet is our own placed item, not loot on the Lost One** (his ref is not persistent).
  It is disabled until stage 10 and can be taken from then. It counts once the letter is found,
  so a player who reaches it first is not stuck.
- **A player who cleared the monastery before the quest**: the wall is still there, the tablet
  appears at stage 10, and a letter already in the inventory moves the quest from 10 to 30 a few
  seconds after it starts.
- **Every step has a net.** The quest script checks the inventory every 5 seconds from stage 10
  to 39, so the quest moves on even if an event on the letter, the wall or the tablet were lost.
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

### Her shop

Her own vendor faction, merchant chest and stock hook, with the eleven Master tomes in a
LeveledItem behind a Global that the reward line sets to 0, as for Adrian. Below Master she
sells Elementalism tomes by level from the start of the quest line.

### Her sister

The corpse in the Dock Storage `EAMdockshop` (ref `0A228B`, at -866, -202, 6) is Talia's
younger sister Maren, a novice of the League. Finding her is the quest. Our **Unsent Letter**
lies on the floor beside her (ref `D77`, persistent, at -895, -178, 0.5). Reading or taking it
is "finding her": it explains the ruins, hands the player her paper and charcoal, and is what
Talia is given first at the hand-in. The corpse's own record (name "Apothecarius") is left as
EAM has it.

### Records and budget

- Masters in the built plugin: `Skyrim.esm`, `Enderal - Forgotten Stories.esm`, `EAM SE -
  Enderal Apothecarii Monastery.esp` (`Update.esm` is not declared; nothing references it).
- New placed refs: the wall activator, the tablet, the sister's letter. Each sits in an
  override of an EAM cell that carries only the cell header and our ref. In `SuntempleAlchemy`:
  her merchant chest and the two markers of the scene.
- Overrides of Enderal records: Talia's NPC record and the header of `SuntempleAlchemy`.
  **No EAM record other than the three cell headers is overridden.**
- FormIDs: `D60`–`DD3` in use, of which `D6D`, `DBE`, `DBF`, `DC2`, `DC3` are burned (records
  of the first version). The table is in `src/MasterTomes/tools/tsc-common.ps1`.

## To verify before building

- MQ11b completes at **stage 250** **[read]**, so the gate is `GetStage MQ11b >= 250`. Still to
  check: that the player is free to travel between MQ11b and MQ12a.
- A player who missed the gate key in Adila's cave cannot enter the monastery. The mod's page
  calls it very hard to miss.
- That EAM loads and its monastery is reachable on Enderal 2.1.4.4.
- An actor in two Vendor factions: which chest opens. Talia may have to leave `0F76C8`, which
  also owns the shop.

## Script (as built, 2026-12-19)

Talia's lines. "P:" is the player's prompt. The text is the user's; the generators hold it
verbatim and `src/MasterTomes/VOICE-SCRIPT.md` is generated from the built records.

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

P: "I'll find her." (stage 10; she gives nothing)

- "Thank you. She has my face and worse manners. You will know her."
- "Walk blessed. And dress warmly."

P: "I can't promise that now."

- "Then I will ask again."

Hello while the player is away (stages 10 to 39):

- "Back already? It is a long road north. I can wait."

### The hand-in (stage 40)

P: "I've been to the monastery."

- "You are back. And you are not smiling. Tell me plainly."

P: "Maren is dead. The Red Madness broke out during the storm. She wrote you this." (she takes the letter)

- "Give it here."
- "She was always the one who ran towards things. I told her the north would cure her of it."
- "Thank you for bringing it. I would rather know."

P: "She asked for her work to be finished. This is the inscription, and the piece that was missing." (she takes both; stage 45)

- "Let me see."
- "She was right. These are not prayers. Look. The same sign, again and again, and beside it a beast with its jaws open."
- "Legend says that dragons linger in the Frostcliff Mountains. These people did not think it a legend. They watched one breathe, and wrote down what the air did."
- "An elementalist searches for the eventuality in which the air burns. A dragon lives in it. Give me a moment at the table. Maren would not forgive me if I left it unread."

She speaks first after the cast (stage 48):

- "There. Did you see how little that cost me?"

P: "Did it work?"

- "It worked. Fire, frost and storm, each written the way a dragon makes it."
- "I can teach you one of them now. The rest I will write out for sale once my hand stops shaking. Which will it be?"

P: "Fire." / "Frost." / "Lightning." (gives the tome; stage 50)

- "Then take it. And mind where you point it."

Hello after the quest:

- "Walk blessed. The shelf is full, if you have the coin."

### Written items

**Unsent Letter** (beside the sister's body):

> Talia,
>
> You were right about the cold and wrong about everything else. I like it here. Or I did.
>
> I never told you what I was working on. The monastery stands on ruins older than anything in
> your books. Another novice, Adila Dal'Varek, found the way down, and for a year the two of us
> copied what is carved there. In the deepest chamber there is a wall of writing, with a beast
> beside every line, its jaws open. Adila believed it was a record of how they made fire and
> frost. Then she left without a word, and I went on alone.
>
> I never finished. The wall is broken, and the piece that is missing lies in the old halls
> under the dock tower, where something still breathes frost. My paper and charcoal are with me.
> Whoever finds this: finish the copy and take it to my sister in the Sun Temple. She will know
> what to do with it.
>
> The sick ones the Order sent us broke loose in the storm. Magister Dal'Ran got four of us down
> the tower to the docks. We barred the door. He stopped answering me this morning.
>
> I am cold, and I am writing badly. Do not come north.
>
> Maren

**Items:** "Maren's Paper and Charcoal", "Rubbing of an Ancient Inscription", "Inscribed
Tablet"; the wall reads "Ancient Inscription" / "Take a rubbing".

**Objectives:** 10 "Travel to the monastery of the Apothecarii in the Frostcliff Mountains";
20 "Find Talia's sister Maren"; 30 "Copy the inscription in the Ancient Chamber"; 31 "Find the
missing part of the inscription beneath the Dock Tower"; 40 "Bring Maren's letter and her work
to Talia Flamedrink"; 48 "Speak to Talia Flamedrink".

**Journal:**

- 10: "Talia Flamedrink, an Apothecarius in the Sun Temple, has had no letter from her sister Maren in three moons. Maren is a novice at the League's monastery in the Frostcliff Mountains. Talia asked me to travel there and find her."
- 20: "The monastery is dead. I should look for Maren."
- 30: "I found Maren dead in the dock storage, with a letter to her sister. She and Adila Dal'Varek had been copying an inscription in ruins beneath the monastery, older than anything known. Maren asked that her work be finished: the inscription is in the deepest chamber, and its missing piece lies in the old halls under the dock tower."
- 40: "I have a rubbing of the inscription and the tablet that completes it. I should bring them and Maren's letter to Talia in the Sun Temple."
- 50: "Talia read the inscription as an older people's record of how a dragon makes fire, frost and storm. She gave me a Master tome and now sells the others."
