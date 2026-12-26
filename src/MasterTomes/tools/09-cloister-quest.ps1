#requires -Version 5.1
<#
.SYNOPSIS
  Elementalism, part 2: the quest "The Silent Cloister". Run after 08-talia-npc.ps1.
  Design and the verbatim script: arch-docs/MasterTomes/design-elementalism.md.

.DESCRIPTION
  THE QUEST `_TSC_SilentCloister` (StartGameEnabled + SEQ, so its script runs from the start and
  its journal entry appears with stage 10). Logic lives in `_TSC_CloisterQuest`, a second script
  on the quest; `_TSC_QF_SilentCloister` holds the stage fragments, which only move objectives.
  The quest is about finding Talia's sister, along the monastery's own key path; the ruins come
  out of the note she left in the dormitory.

    --  THE FORCE GREET. Once the player is inducted and back from "All the Dead Souls", Talia
        walks up in her shop and asks for help (package `_TSC_TaliaForceGreet`, 08). Her opening
        line is the starting topic of a Blocking branch, as SureAI's Duneville gate guard has it
        (GuardDialogue_Guard_Blocking 14CF14); as it begins, `_TSC_TaliaAsked` goes to 1, which
        switches the package off for good and shows "You asked for my help." instead, for a
        player who declined or walked away.
    10  "I'll find her." Objective 10 points at the monastery mod's own map marker (0415E4,
        persistent, so alias 0 can hold it). The quest script checks every 5 seconds, and every
        second within 6000 units of it; once the main gate (032677, temporary) is loaded, alias 0
        is moved onto the gate.
    20  The main gate is unlocked, or the player is in a room inside the walls. "Search the dormitory for Talia's sister": the marker is on Maren's Journal, on
        a table by a bed on the dormitory's ground floor (alias 5).
    22  The journal read or taken (`_TSC_MarenNote`). Her paper and charcoal come with it. "Find
        the key to the chapel": no marker (the journal says where) until the player is in the
        Abbot's Room, and then the marker is on the key itself (alias 6). The Chapel Key lies in
        the Abbot's Room, whose own key now lies on the upper floor of the Library (THE KEY ORDER).
    24  The player holds EAM's Chapel Key 02B330, or stands in the chapel anyway. "Deal with the
        Abbot in the chapel": the marker is alias 6, ON THE ABBOT (see THE MARKER below).
    25  The Abbot is dead. "Take the Dock Tower Key from the Abbot's body", marker on the body.
    26  The player holds the Dock Tower Key 06D586 (from him, or from the one other corpse that
        carries it), or already holds a piece of the work. Two objectives: 26 "Go down the Dock
        Tower and find Maren" (alias 6: the tower's door in the grounds, then her letter once
        the player is in the tower or at the docks) and 31 the tablet (alias 3, shown by a
        target condition only inside the tower). The inscription is NOT asked for yet.
    30  The Unsent Letter beside Maren's body read or taken (`_TSC_Letter`), from ANY stage. It
        goes into the inventory, and so does the key to the old way that her body carries. Now
        30 "Copy the inscription in the Ancient Chamber" (alias 6: the door behind the
        dormitory's cabinet, then the wall once the player is in the chamber).
    40  Letter found, rubbing held, tablet held, in any order. Back to Talia (alias 1).
    42  Handed in. She needs a day (24 game hours, TranslationDays in the quest script, which
        checks the clock every 5 seconds); her shop stays open. Objective 42, no marker.
    44  The day has passed. "Return to Talia Flamedrink": she tells what the wall says.
    45  "Stand back from the table." She walks to it; 46 she casts; 48 she speaks first.
    50  One Master tome of three; the eleven go on her shelf. 300 experience, quest complete.

  THE ABBOT is read, not hooked: EAM's ref is not overridden and carries nothing of ours. The
  quest script looks him up, Game.GetFormFromFile(0x042F60, EAM), on every check. While the
  player is in EAMchapel that finds him (seen in game 2026-12-19: no "not there" line in the
  log), and then alias 6 is moved onto him with ForceRefTo, and dead, disabled, or absent on
  two checks in a row is "dead" (stage 25). In the chapel the check runs every second.
  The Dock Tower Key is a separate sign (stage 26): it opens the tower whoever it came from.

  ORDER DOES NOT MATTER. Progress() computes the furthest stage earned from seven facts (journal
  found, chapel key held, in the chapel, Abbot dead, tower key held, letter found, pieces held)
  and jumps there; ShowStage() then ticks what was done and withdraws what was gone round.
  Orders checked by hand against the script (2026-12-20), each ending at 40 with nothing open:
    journal, chapel key, Abbot, his key, letter, wall, tablet   (the straight path)
    journal, then the library's way: wall, letter, tablet       (22 -> 26; 22 withdrawn)
    letter first, then wall, tablet; journal never read         (20 -> 30 -> 40; 20 withdrawn)
    letter, wall, tablet, and THEN the journal                  (40 already: nothing reopens,
                                                                 no paper handed out)
    tablet before the journal, then journal                     (20, then 22 -> 26 at once)
    wall tried before journal and letter                        (refused; works after either)
    tower key from the other corpse, Abbot alive                (24 -> 26; 24 withdrawn)
    Abbot killed and left unlooted, pieces fetched the other way (25 -> 26; 25 withdrawn)
    journal, letter or keys had BEFORE the quest started        (applied on the first check)

  WHAT KEEPS IT FROM BREAKING
    * One function, Progress(), looks at what the player has done and holds, and only moves the
      quest forward. The two books, the wall and the tablet call it from their events and the
      update calls it every 5 seconds from stage 10 to 39, so a lost event costs seconds.
    * The objectives of stages 20 to 40 are set by the quest script (ShowStage), not by stage
      fragments: a fragment calling back into the script that is inside SetStage would wait on
      it. The update re-applies them, which also covers a stage set from the console.
    * The letter is held by alias 4 as a quest object: it cannot be dropped or sold, so it is
      there at the hand-in. `GiveLetter` clears the alias before taking it.
    * The wall gives a rubbing once the journal or the letter is found, with or without the paper. Before
      that it says there is nothing to copy it with.
    * The tablet is our own ref, not loot on the Ancient Lost One. It is disabled until stage 10
      and can be taken from then; it counts from stage 22.
    * What the player did BEFORE the quest (note or letter read, Abbot killed and looted) is
      remembered by the quest script, which runs from game start, and applied once it begins.
    * The hand-in needs both pieces in the inventory and Talia inside her shop, where the
      scene with her table plays. A player who leaves half way is offered only what is left.

  IN THE MONASTERY. Each of EAM's cells is overridden with its own header (EAM is the only
  plugin carrying them), no navmesh, and only our ref:
    EAMritual   the activator `_TSC_InscriptionAct` over the broken wall 08C8BC: the same model,
                position and rotation at scale 0.98. The wall is a concave arc around its own
                origin (the cell's navmesh runs across that origin), so shrinking it brings the
                inscribed face about 10 units TOWARDS the player, in front of EAM's static.
    EAMdockshop the Unsent Letter, persistent, on the floor beside the dead Apothecarius 0A228B
    EAMdormitory Maren's Journal, persistent, on the table 01139A by a bed on the ground floor
  EAM's own records are no longer overridden: the first version hung a script on its book
  "Dal'Ran's Note" 0BA76D, and that override and `_TSC_DalRanNote` are gone.

  THE SCENE AT HER TABLE reuses Adrian's machinery (packages in 08, script in the quest):
  blocked activation with "This person is busy.", a travel package, a real cast from a UseMagic
  package of a spell whose effect carries RitualSpellEffect, and Activate(player) so that her
  stage-48 Hello opens the conversation. The effect has the look of the fire ritual
  FireDamageFFSelfArea100. There is no lasting visual on the table (the design asks for none).

  NOT BUILT: the MQ14 deadline. Light Magic's quest does not have it either (07, "NOT BUILT YET").

  Idempotent: rewrites its own files, and removes those of the first version (Remove-Stale).
#>
[CmdletBinding()]
param()
. (Join-Path $PSScriptRoot 'tsc-common.ps1')
if (-not (Test-Path -LiteralPath (Join-Path $tree ('Quests\_TSC_TaliaDialogue - {0:X6}_{1}.yaml' -f $ID.DlgQuest, $ESP)))) { throw 'run 08-talia-npc.ps1 first' }
foreach ($s in '_TSC_QF_SilentCloister', '_TSC_CloisterQuest', '_TSC_Letter', '_TSC_MarenNote', '_TSC_Inscription') {
  if (-not (Test-Path -LiteralPath (Join-Path $repo "src\MasterTomes\Scripts\compiled\$s.pex"))) { throw "compile $s.psc first" }
}
foreach ($s in '_TSC_DalRanNote', '_TSC_TIF_CloisterSister', '_TSC_Tablet') {
  foreach ($f in "source\$s.psc", "compiled\$s.pex") { if (Test-Path -LiteralPath (Join-Path $repo "src\MasterTomes\Scripts\$f")) { throw "retired script still present: $f" } }
}

# ---------------------------------------------------------------- text (verbatim from the user, 2026-12-19)
$questName = 'The Silent Cloister'
$journal10 = "Talia Flamedrink, an Apothecarius in the Sun Temple, has had no letter from her sister Maren in three moons. Maren is a novice at the League's monastery in the Frostcliff Mountains. Talia asked me to travel there and find her, and gave me a key to its main gate."
# 20 to 50, Maren's journal, her letter and Talia's lines from the hand-in on are drafts of
# 2026-12-20 for the user to tweak (round 5: the key order, and the cure as Maren's motive).
$journal20 = "The monastery is dead. Maren was a novice here, so I should search the dormitory for her."
$journal22 = "In the dormitory I found Maren's journal, with her paper and charcoal. She and another novice, Adila Dal'Varek, were copying a wall of writing in ruins under the cloister, and Maren came to believe it records a cure for the Red Madness. When the sick broke loose the Abbot shut himself in the chapel with the key to the Dock Tower, and Maren went down to the docks by an old way with a Magister Dal'Ran and a few others. The chapel's key lies in the Abbot's rooms, and Maren thought Adila kept a key to those in her own room."
$journal23 = "In Adila's room I found a key to the Abbot's rooms. The key to the chapel should be in there."
$journal26 = "I have the Dock Tower Key. Maren went down to the docks, so I should go down the tower and look for her."
$journal27 = "I am in the Dock Tower. Maren came down this way to the docks, or near enough; she should be somewhere below."
$journal28 = "I found Maren dead in the dock storage. On her body were a note for her sister and the key to the old way, which opens a cabinet in the dormitory. She believed the wall beneath the monastery records a cure for the Red Madness, but she never finished copying it. I should finish the copy and take it to Talia."
$journal30 = "Behind the cabinet in the dormitory I found the last of Adila's diaries. The way down to the Ancient Chamber is open, and the wall Maren was copying lies at the bottom of it."
$journal40 = "I have Maren's note and a rubbing of the inscription. She believed it holds a cure for the Red Madness. I should bring both to Talia in the Sun Temple."
$journal42 = "I gave Talia the note and the rubbing. She can read the signs, but she needs a day to do it properly."
$journal44 = "A day has passed. Talia should have finished reading the inscription."
$objective42 = "Give Talia a day to read the inscription"
$objective44 = "Return to Talia Flamedrink"
$journal50 = "Talia read the inscription. The cure Maren hoped for was only fire: the old people burned their afflicted, as the Order does. But the wall also records how they shaped fire, frost and lightning, and from that Talia gave me a Master tome and now sells the others."
$objective10 = "Travel to the monastery of the Apothecarii in the Frostcliff Mountains"
$objective20 = "Search the dormitory for Talia's sister"
$objective22 = "Go to Adila's room"
$objective23 = "Gain access to the Chapel"
$objective24 = "Confront the Abbot"
$journal24 = "I have the key to the chapel. The Abbot shut himself in there with the key to the Dock Tower, and those who went in after him did not come out."
$objective25 = "Take the Dock Tower Key from the Abbot's body"
$journal25 = "The Abbot is dead. He took the key to the Dock Tower into the chapel with him, so it should be on his body."
$objective26 = "Enter the Dock Tower"
$objective27 = "Find Maren"
$objective28 = "Find the secret cabinet in the dormitory"
$objective30 = "Find the ancient chamber"
$objective32 = "Scribe a copy of the ancient text"
$journal32 = "I have found the ancient chamber. The wall Maren was copying is here, and I should scribe a copy of its text for Talia."
$objective40 = "Bring Maren's note and her work to Talia Flamedrink"
$objective48 = "Speak to Talia Flamedrink"

$greetLines = @("Prophet. A moment, please. I need your help, and I do not ask that lightly.")
$wantPrompt = "What is it?"
$reaskPrompt = "You asked for my help."
$wantLines = @(
  "My sister Maren is a novice at our monastery, in the north of the Frostcliff Mountains. I have not had a letter from her in three moons."
  "The road was snowed in, so I told myself that was the reason. Now the traders say it is open again, and still nothing comes down it."
  "Will you go there and find her for me?"
)
$acceptPrompt = "I'll find her."
$acceptLines = @(
  "Thank you. She has my face and worse manners. You will know her."
  "Take this. It opens the main gate. I never gave it back when I stopped teaching there."
  "Walk blessed. And dress warmly."
)
$declinePrompt = "I can't promise that now."
$declineLines = @("Then I will ask again.")
$helloAway = "Back already? It is a long road north. I can wait."
$handInPrompt = "I've been to the monastery."
$handInLines = @("You are back. And you are not smiling. Tell me plainly.")
$sisterYesPrompt = "Maren is dead. The Red Madness broke out during the storm. She wrote you this."
$sisterYesLines = @(
  "Give it here."
  "'Do not be angry that I stayed.' Of course I am angry. I told her she would hate the cold, and she was happy there."
  "Thank you for bringing it. I would rather know."
)
$piecesPrompt = "She thought the wall she was copying holds a cure for the Red Madness. I finished the copy."
$piecesLines = @(
  "A cure. So that is why she stayed when she could have run."
  "Let me see. These are the signs from her margins. I asked about them in every letter, and she only ever told me to guess. So I did. I can read more of this than she knew."
  "But not at a glance. Give me a day. Maren would not forgive me if I did this badly."
)
$helloFound = "You have news. I can see it. Finish what you must, and then tell me all of it."
$helloReading = "Not yet. Some of these signs fight me. Come back when the day is out."
# Stage 44, a day later: what the wall says, before she tries any of it.
$helloReady = "There you are. I have read it. All of it."
$curePrompt = "Is it the cure?"
$cureLines = @(
  "No. Maren took this sign for mending. It means cleansing. They burned the afflicted, and when that was not enough, they burned the houses."
  "The Order does as much already. My sister died for something any Keeper could have told her."
)
$sorryPrompt = "I'm sorry. Was it all for nothing?"
$sorryLines = @(
  "No. The rest of the wall is not about the sick. It is how those people made fire, and frost, and lightning. They watched some beast breathe, and wrote down what the air did."
  "I wanted a witness before I tried it. Stand back from the table."
)
# Stage 48, straight after the cast.
$helloDone = "It works. Maren, you stubborn girl, it works."
$resultPrompt = "What will you do with it?"
$resultLines = @(
  "Write it down, every line of it. She gave that wall everything she had, and I will not let it go back into the dark."
  "The first tome is yours. The others go on my shelf. Fire, frost or lightning?"
)
$rewardLines = @("Then take it. And mind where you point it.")
$rewards = @(
  @{ Topic = $ID.FireTopic;  Info = $ID.FireInfo;  Edid = '_TSC_Cloister_RewardFire';      Prompt = 'Fire.';      TomeEdid = '_44E_SpellBookFireBall' }
  @{ Topic = $ID.FrostTopic; Info = $ID.FrostInfo; Edid = '_TSC_Cloister_RewardFrost';     Prompt = 'Frost.';     TomeEdid = '_44E_SpellBookFrostwind' }
  @{ Topic = $ID.ShockTopic; Info = $ID.ShockInfo; Edid = '_TSC_Cloister_RewardLightning'; Prompt = 'Lightning.'; TomeEdid = '_44E_SpellBookChainLightning' }
)
# Round 5 (2026-12-20): she carries the key to the old way, and the cure is why the copy matters.
# Adila stays (user).
$letterName = 'Note for Talia'
$letterParagraphs = @(
  "Talia,"
  "If anyone comes looking, I hope it is not you. But I know you, so I am keeping this on me."
  "You were right about the cold and wrong about everything else. I was happy here."
  "Magister Dal'Ran brought a few of us down by the old way. Not all of us reached the docks. He stopped answering me this morning, and it is very quiet now."
  "You always asked about the signs in my letters. They come from a wall under the cloister. I think the people who carved it had the Red Madness too, and found a cure. I never finished the copy, and you could always read what I could not. The key I carry opens the cabinet in the cellar of the dormitory. The way down is behind it."
  "Do not be angry that I stayed. I wanted to be the one who brought it to you."
  "My fingers are too cold to go on. Walk blessed, big sister."
  "Maren"
)
$noteName = "Maren's Journal"
# The order of events is EAM's: the Order's request is in Adila's Year 2 diary and the living sick
# in the Abbot's Notes on her, so both come BEFORE she leaves; and Dal'Ran's Note has him flee with
# some novices and lose people on the way.
# Grounded in EAM's own books: Adila's three diaries (she joined as a novice, found the hidden
# room, kept her father's black stone, was watched by the Abbot and left), the Research Orders
# and the Abbot's Notes (the Order asked for a cure for the Red Madness and the sick were brought
# in alive), the Novice Diary (Magister Dal'Ran). Ours: the year of copying the wall together
# (user, round 3), and that the wall's makers had the Madness too and Maren takes its unread part
# for their cure (user, round 5; she is wrong, and must not know it). The chapel's keys are spelt
# out as this plugin now has them: the Chapel Key 02B330 lies in the Abbot's Room, and the
# Abbot's Room Key 02B32A in Adila's room beside her Year 1 diary (user, 2026-12-20; Year 3 has
# her take the stone back from the Abbot). The key to the old way is on her.
$noteParagraphs = @(
  "My first spring here."
  "Talia said I would hate the cold. I do. I like everything else. The rooms are small, the Magisters are sharp, and the Abbot has an ear for every one of us. One of the older novices is Adila Dal'Varek. Everybody knows what happened to her family, and nobody says it to her face. She shares my table in the library and hardly speaks."
  "Autumn."
  "The Order has asked us for a cure for the Red Madness, and the Abbot is having the sick brought here alive. We hear them at night."
  "My second winter."
  "Adila showed me something tonight and made me swear to keep it. There is an old way down, behind the dormitory, into halls far older than the cloister. At the bottom is a chamber with a wall of writing, and a beast with open jaws beside every line. We have begun to copy it."
  "Autumn again."
  "Most of a year of rubbings, and I can read one sign in five. The lower halls under the Dock Tower are older still, and something walks down there that we did not care to meet. Adila has changed. She keeps a black stone of her father's and will not let it out of her hand. The Abbot watches her."
  "First snow."
  "Adila is gone. She left the key to the old way on my bed, and a note for me down in the old halls. I left it there. I will not do what she asks. I carry the key now."
  "Midwinter."
  "Today I went to look at the sick, and then at the wall. The people who built those halls carved the same thing: their own kin turning on them, and the sign for red above. They had the Madness too. The lines after it, which I cannot yet read, begin with their sign for mending. I think they wrote down their cure. I have told no one. I must finish the copy."
  "Third night of the storm."
  "The sick have broken loose, and some of our own have turned with them. I can hear them in the yard. The Abbot is not himself. He took the key to the Dock Tower and shut himself in the chapel, and those who went in after him have not come out."
  "The chapel is locked now, its key is in his rooms, and those are locked as well. I told no one that Adila had a key to his rooms. She used it the night she took her father's stone back, and I doubt she took it with her. But nobody here could face him."
  "So it is the old way. Magister Dal'Ran is gathering the few of us who are still well, and we go down to the docks tonight. I am leaving my paper and charcoal with this book."
  "Talia, if it is you who reads this: the wall must be copied. It may be the only cure there is."
  "Maren"
)
# EAM's "Scribbled Note" 0BA76B in the Ancient Chamber, by Adila: now written to Maren (user,
# 2026-12-24). EAM's three translated runes are kept; they belong to the fountain. It lies on a shrine
# deeper in than the fountain, about 10000 units from the wall.
$adilaParagraphs = @(
  "Maren,"
  "I am leaving tonight."
  "The black stone led me here, and it has shown me what these people could do. They were older than the Pyreans, and stronger."
  "Be careful of the red water. They called it the blood of the goddess. It wakes the magic in whoever drinks it, but it takes something in return, and I do not know that it ever stops taking. It is dangerous, and I will not risk my life on it. The stone is all I need."
  "But you have no stone, and you could make use of the power here. Then come and find me. There are people who murder and sleep soundly, and nobody lifts a hand against them. Help me punish the wicked, Maren. They have earned it."
  "I have put the old runes into our tongue for you:"
  "'Drink the blood of the goddess to receive her blessing.'"
  "'Pain and Exhaustion for an eternity'"
  "'Creation from two dimensions'"
  "Adila"
)
$paperName = "Maren's Paper and Charcoal"
# Names the design leaves open.
$rubbingName = 'Rubbing of an Ancient Inscription'
$wallName = 'Ancient Inscription'
$wallVerb = 'Take a rubbing'

# No Elder Scrolls term may reach the player (the wall is "the inscription" or "a wall of writing").
$allText = $adilaParagraphs + @($noteName, $journal42, $journal44, $objective42, $objective44, $helloFound, $helloReading, $helloReady, $curePrompt, $sorryPrompt, $journal22, $journal23, $journal24, $journal25, $journal26, $journal27, $objective22, $objective23, $objective24, $objective25, $objective26, $objective27, $journal28, $objective28, $journal32, $objective32) + $noteParagraphs + @($questName, $journal10, $journal20, $journal30, $journal40, $journal50, $objective10, $objective20, $objective30, $objective40, $objective48, $wantPrompt, $reaskPrompt, $acceptPrompt, $declinePrompt, $helloAway, $handInPrompt, $sisterYesPrompt, $piecesPrompt, $helloDone, $resultPrompt, $letterName, $paperName, $rubbingName, $wallName, $wallVerb) + $greetLines + $wantLines + $acceptLines + $declineLines + $handInLines + $sisterYesLines + $piecesLines + $cureLines + $sorryLines + $resultLines + $rewardLines + $letterParagraphs
foreach ($s in $allText) { if ($s -match "(?i)\b(shout|thu'?um|draugr|dragon priest|word wall|dovah|nord|dwemer|daedr|tamriel|skyrim)") { throw "Elder Scrolls term in: $s" } }

# What the first version wrote and this one does not.
Remove-Stale 'DialogTopics' '_TSC_Cloister_MadnessTopic - *'
Remove-Stale 'DialogTopics' '_TSC_Cloister_SisterFoundTopic - *'
Remove-Stale 'DialogTopics' '_TSC_Cloister_SisterNotFoundTopic - *'
Remove-Stale 'Globals' '_TSC_SisterBeatDone - *'
Remove-Stale 'Books' "_00E_Notizblatt_EAMdocksnote - 0BA76D_*"
# Round 7 (2026-12-20): the tablet is gone; the Ancient Note beside it is what the player takes.
Remove-Stale 'MiscItems' ('_TSC_InscriptionTablet - {0:X6}_*' -f 0xD72)

$tsc = Fk $ID.Quest; $q = $ID.Quest

# ---------------------------------------------------------------- the monastery's own records
$eamRecord = Read-Text (Join-Path $eamTree 'RecordData.yaml')
if ($eamRecord -notmatch [regex]::Escape("ModKey: $EAM")) { throw 'reference/mods/EAM/esp is not the monastery mod' }
$eamVyn = Read-Text (Join-Path $eamTree 'Worldspaces\Vyn - 001D3C_Skyrim.esm\RecordData.yaml')
# Its map marker: a persistent ref in Vyn's persistent cell, which is what a quest alias needs.
$mk = [regex]::Match($eamVyn, "(?m)^  - MutagenObjectType: PlacedObject\n    FormKey: 0415E4:$([regex]::Escape($EAM))\n    MajorRecordFlagsRaw: 1024\n    SkyrimMajorRecordFlags:\n    - 0x400\n    Base: 000010:Skyrim\.esm\n    MapMarker:\n      Name:\n        TargetLanguage: English\n        Value: Apothecarii Monastery\n")
if (-not $mk.Success -or $mk.Index -lt $eamVyn.IndexOf("`n  Persistent:`n")) { throw "EAM's map marker 0415E4 is missing, renamed or no longer persistent" }
$fkMonastery = "0415E4:$EAM"
# The main gate behind it, which the quest script watches (CheckGate): locked, and only by Talia's key.
$gateCell = Read-Text (Join-Path $eamTree 'Worldspaces\Vyn - 001D3C_Skyrim.esm\-1, 1\-3, 4\EAMmain - 11A55C_Skyrim.esm\RecordData.yaml')
if ($gateCell -notmatch "(?m)^  FormKey: 032677:$([regex]::Escape($EAM))\n  Base: 1092A9:Skyrim\.esm\n(?:  [^\n]*\n)*?  Lock:\n    Level: 255\n(?:    [^\n]*\n)*?    Key: 042F45:$([regex]::Escape($EAM))\n") { throw "EAM's 032677 is no longer the main gate, locked to the key 042F45" }
foreach ($lookup in '0x032677', '0x00220A', '0x0022FD', '0x0022B0', '0x002122', '0x002FD1', '0x002F9F') { if (-not (Read-Text (Join-Path $PSScriptRoot '..\Scripts\source\_TSC_CloisterQuest.psc')).Contains("GetFormFromFile($lookup, ")) { throw "_TSC_CloisterQuest.psc no longer looks up $lookup" } }
foreach ($room in 'EAMdormitory - 00220A', 'EAMabbotroom - 0022FD', 'EAMkitchen - 0022B0', 'EAMrefectory - 002122', 'EAMstudyroom - 002FD1', 'EAMwarmthroom - 002F9F') { if (@(Get-ChildItem -Path (Join-Path $eamTree 'Cells\*\*\*') -Directory -Filter "${room}_*").Count -ne 1) { throw "EAM's room $room is gone" } }
# The Abbot. A temporary ref in EAM's chapel, so no alias can hold him and we do not override
# him: the quest script looks him up by FormID (0x042F60, hardcoded there) while the player is
# in the chapel, and also takes the Dock Tower Key he carries as proof. Objective 22's marker is
# the chapel's outer door instead, which is persistent like every load door.
$fkChapelCell = "00145F:$EAM"; $fkDockTowerKey = "06D586:$EAM"; $fkChapelDoor = "00A80F:$EAM"
$esc = [regex]::Escape($EAM)
$chapelText = Read-Text (Join-Path $eamTree "Cells\5\1\EAMchapel - 00145F_$EAM\RecordData.yaml")
if ($chapelText -notmatch "(?m)^- MutagenObjectType: PlacedNpc\n  FormKey: 042F60:$esc\n  Base: 042F5F:$esc\n") { throw "EAM's Abbot is no longer ref 042F60 of NPC 042F5F in EAMchapel" }
if ($chapelText.IndexOf("FormKey: 042F60:$EAM") -lt $chapelText.IndexOf("`nTemporary:`n")) { throw 'the Abbot ref is now persistent: an alias could hold him' }
$abbot = Read-Text (Find-Record $eamTree 'Npcs' '042F5F')
if ($abbot -notmatch "(?m)^  Value: Abbot$" -or $abbot -notmatch "(?m)^    Item: 06D586:$esc$") { throw "EAM's 042F5F is no longer the Abbot carrying key 06D586" }
if ((Read-Text (Find-Record $eamTree 'Keys' '06D586')) -notmatch '(?m)^  Value: Dock Tower Key$') { throw '06D586 is no longer the Dock Tower Key' }
# The chapel's own key path, which Maren's journal spells out and stage 24 waits on: the Chapel
# Key lies in the Abbot's Room. In EAM the Abbot's Room Key is on the dead Arcanist in the Warmth
# Room (asserted here); THE KEY ORDER below moves it to the Library.
if ((Read-Text (Find-Record $eamTree 'Keys' '02B330')) -notmatch '(?m)^  Value: Monastery, Chapel Key$') { throw '02B330 is no longer "Monastery, Chapel Key"' }
if ((Read-Text (Find-Record $eamTree 'Keys' '02B32A')) -notmatch "(?m)^  Value: Monastery, Abbot's Room Key$") { throw '02B32A is no longer the Abbot''s Room Key' }
$abbotRoom = Read-Text (Join-Path $eamTree "Cells\7\5\EAMabbotroom - 0022FD_$EAM\RecordData.yaml")
if ($abbotRoom -notmatch "(?m)^  Value: Monastery, Abbot's Room$" -or $abbotRoom -notmatch "(?m)^  Base: 02B330:$esc$") { throw 'the Chapel Key no longer lies in the Abbot''s Room' }
$arcanist = Read-Text (Find-Record $eamTree 'Npcs' '0BE5E0')
if ($arcanist -notmatch '(?m)^  Value: Arcanist$' -or $arcanist -notmatch "(?m)^    Item: 02B32A:$esc$") { throw 'the Arcanist 0BE5E0 no longer carries the Abbot''s Room Key' }
$warmth = Read-Text (Join-Path $eamTree "Cells\1\9\EAMwarmthroom - 002F9F_$EAM\RecordData.yaml")
if ($warmth -notmatch '(?m)^  Value: Monastery, Warmth Room$' -or $warmth -notmatch "(?m)^  Base: 0BE5E0:$esc$") { throw 'the Arcanist is no longer in the Warmth Room' }
if ((Read-Text (Join-Path $PSScriptRoot '..\Scripts\source\_TSC_CloisterQuest.psc')) -notmatch [regex]::Escape("GetFormFromFile(0x02B330, `"$EAM`")")) { throw "_TSC_CloisterQuest.psc no longer looks up the Chapel Key as 0x02B330 in $EAM" }
if ((Read-Text (Join-Path $PSScriptRoot '..\Scripts\source\_TSC_CloisterQuest.psc')) -notmatch [regex]::Escape("GetFormFromFile(0x042F60, `"$EAM`")")) { throw "_TSC_CloisterQuest.psc no longer looks up the Abbot as 0x042F60 in $EAM" }
if ((Read-Text (Join-Path $PSScriptRoot '..\Scripts\source\_TSC_CloisterQuest.psc')) -notmatch [regex]::Escape('GetAlias(6) as ReferenceAlias')) { throw '_TSC_CloisterQuest.psc no longer moves alias 6 onto the Abbot' }
# THE MARKER ON THE ABBOT. Alias 6 is the target of objectives 24 and 25. In the record it holds
# an XMarker of ours at his place in the chapel (persistent, so it leads there from the grounds
# through the chapel's door); once the player is in the chapel the quest script finds him and
# calls ForceRefTo, so the marker sits on the man, and afterwards on his body. EAM's ref is not
# overridden: making another mod's temporary ref persistent would move it between record groups
# in every load order, for the sake of one marker. He also carries the Dock Tower Key, as does
# one other of the dead (the Curarium's "Grotesque Apothecarius" 042F55), so the key alone
# does not prove him dead; the script tells the two apart.
# THE MARKER ON THE CHAPEL KEY (objective 22 targets alias 6 as well). At stage 22 the script
# keeps that alias EMPTY, so the objective has no marker, except while the player stands in the
# Abbot's Room with the key still lying there: then the alias holds EAM's key ref 042F4A.
$keyAt = [regex]::Match($abbotRoom, "(?m)^- MutagenObjectType: PlacedObject\n  FormKey: 042F4A:$esc\n(?:  [^\n]*\n)*?  Base: 02B330:$esc\n(?:  [^\n]*\n)*?  Placement:\n    Position: ([^\n]+)\n")
if (-not $keyAt.Success) { throw "the Chapel Key is no longer EAM's ref 042F4A in the Abbot's Room" }
foreach ($lookup in '0x0022FD', '0x042F4A') { if ((Read-Text (Join-Path $PSScriptRoot '..\Scripts\source\_TSC_CloisterQuest.psc')) -notmatch [regex]::Escape("GetFormFromFile($lookup, ")) { throw "_TSC_CloisterQuest.psc no longer looks up $lookup" } }
if ((Read-Text (Join-Path $PSScriptRoot '..\Scripts\source\_TSC_CloisterQuest.psc')) -notmatch [regex]::Escape(('GetFormFromFile(0x{0:X3}, "{1}")' -f $ID.AbbotMarker, $ESP))) { throw '_TSC_CloisterQuest.psc no longer looks up our chapel marker by its FormID' }
$abbotAt = [regex]::Match($chapelText, "(?m)^  FormKey: 042F60:$esc\n(?:  [^\n]*\n)*?  Placement:\n    Position: ([^\n]+)\n")
if (-not $abbotAt.Success) { throw "the Abbot's placement changed shape" }
$grotesque = Read-Text (Find-Record $eamTree 'Npcs' '042F55')
if ($grotesque -notmatch "(?m)^    Item: 06D586:$esc$") { throw 'NPC 042F55 no longer carries the Dock Tower Key too: the comment above is out of date' }
$chapelCellFile = Join-Path $eamTree "Cells\5\1\EAMchapel - 00145F_$EAM\RecordData.yaml"
Write-Text (Join-Path $tree "Cells\5\1\EAMchapel - 00145F_$EAM\RecordData.yaml") ((Cell-Header $chapelCellFile) + @"
Persistent:
- MutagenObjectType: PlacedObject
  FormKey: $(Fk $ID.AbbotMarker)
  MajorRecordFlagsRaw: 1024
  EditorID: _TSC_AbbotMarker
  SkyrimMajorRecordFlags:
  - 0x400
  Base: 00003B:Skyrim.esm
  Placement:
    Position: $($abbotAt.Groups[1].Value)
  MajorFlags:
  - Persistent

"@ -replace "`r`n", "`n")
# THE MARKER ON THE CHAPEL KEY (objective 23, alias 6). EAM's key ref 042F4A is temporary, so from
# outside the Abbot's Room the alias holds our XMarker on the same spot; in the room the script
# moves it onto the key. Every door into the room opens with the Abbot's Room Key the player then
# holds, or has no lock, so whichever door the engine leads through can be opened.
$abbotRoomFile = Join-Path $eamTree "Cells\7\5\EAMabbotroom - 0022FD_$EAM\RecordData.yaml"
$roomDoors = @($abbotRoom -split "`n- MutagenObjectType: " | Where-Object { $_ -match '(?m)^  TeleportDestination:$' })
if ($roomDoors.Count -lt 1) { throw 'no doors found in the Abbot''s Room' }
foreach ($dl in $roomDoors) {
  if ($dl -match '(?m)^  Lock:$' -and $dl -notmatch "(?m)^    Key: 02B32A:$esc$") { throw 'a door of the Abbot''s Room has a lock the Abbot''s Room Key does not open' }
}
Write-Text (Join-Path $tree "Cells\7\5\EAMabbotroom - 0022FD_$EAM\RecordData.yaml") ((Cell-Header $abbotRoomFile) + @"
Persistent:
- MutagenObjectType: PlacedObject
  FormKey: $(Fk $ID.ChapelKeyMarker)
  MajorRecordFlagsRaw: 1024
  EditorID: _TSC_ChapelKeyMarker
  SkyrimMajorRecordFlags:
  - 0x400
  Base: 00003B:Skyrim.esm
  Placement:
    Position: $($keyAt.Groups[1].Value)
  MajorFlags:
  - Persistent

"@ -replace "`r`n", "`n")
$door = [regex]::Match($eamVyn, "(?m)^    FormKey: 00A80F:$esc\n(?:    [^\n]*\n)*?    TeleportDestination:\n      Door: (00F968):$esc\n")
if (-not $door.Success -or $door.Index -lt $eamVyn.IndexOf("`n  Persistent:`n") -or $chapelText -notmatch "(?m)^  FormKey: 00F968:$esc$") { throw "EAM's door 00A80F no longer leads into the chapel, or is not persistent" }


# ---------------------------------------------------------------- quest
$quest = @"
FormKey: $tsc
EditorID: _TSC_SilentCloister
VirtualMachineAdapter:
  Scripts:
  - Name: _TSC_QF_SilentCloister
  - Name: _TSC_CloisterQuest
    Properties:
    - MutagenObjectType: ScriptObjectProperty
      Name: CastTarget
      Object: $(Fk $ID.CastTarget)
    - MutagenObjectType: ScriptObjectProperty
      Name: ChapelCell
      Object: $fkChapelCell
    - MutagenObjectType: ScriptObjectProperty
      Name: DockTowerKey
      Object: $fkDockTowerKey
    - MutagenObjectType: ScriptObjectProperty
      Name: Letter
      Object: $(Fk $ID.Letter)
    - MutagenObjectType: ScriptObjectProperty
      Name: LetterAlias
      Object: $tsc
      Alias: 4
    - MutagenObjectType: ScriptObjectProperty
      Name: MonasteryMarker
      Object: $fkMonastery
    - MutagenObjectType: ScriptObjectProperty
      Name: Note
      Object: $(Fk $ID.Note)
    - MutagenObjectType: ScriptObjectProperty
      Name: Paper
      Object: $(Fk $ID.Paper)
    - MutagenObjectType: ScriptObjectProperty
      Name: Rubbing
      Object: $(Fk $ID.Rubbing)
    - MutagenObjectType: ScriptObjectProperty
      Name: StandMarker
      Object: $(Fk $ID.StandMarker)
    - MutagenObjectType: ScriptObjectProperty
      Name: TaliaRef
      Object: $fkTaliaRef
    - MutagenObjectType: ScriptObjectProperty
      Name: Vyn
      Object: 001D3C:Skyrim.esm
  FileName: _TSC_QF_SilentCloister
  Fragments:
  - Stage: 10
    Unknown2: 1
    ScriptName: _TSC_QF_SilentCloister
    FragmentName: Fragment_0
  - Stage: 42
    Unknown2: 1
    ScriptName: _TSC_QF_SilentCloister
    FragmentName: Fragment_7
  - Stage: 44
    Unknown2: 1
    ScriptName: _TSC_QF_SilentCloister
    FragmentName: Fragment_8
  - Stage: 45
    Unknown2: 1
    ScriptName: _TSC_QF_SilentCloister
    FragmentName: Fragment_4
  - Stage: 48
    Unknown2: 1
    ScriptName: _TSC_QF_SilentCloister
    FragmentName: Fragment_5
  - Stage: 50
    Unknown2: 1
    ScriptName: _TSC_QF_SilentCloister
    FragmentName: Fragment_6
Name:
$(English $questName '  ')Flags:
- StartGameEnabled
- 0x10
Priority: 50
Filter: Side Quests\Ark\
Stages:
- Index: 10
  LogEntries:
  - Flags: []
    Entry:
$(English $journal10 '      ')- Index: 20
  LogEntries:
  - Flags: []
    Entry:
$(English $journal20 '      ')- Index: 22
  LogEntries:
  - Flags: []
    Entry:
$(English $journal22 '      ')- Index: 23
  LogEntries:
  - Flags: []
    Entry:
$(English $journal23 '      ')- Index: 24
  LogEntries:
  - Flags: []
    Entry:
$(English $journal24 '      ')- Index: 25
  LogEntries:
  - Flags: []
    Entry:
$(English $journal25 '      ')- Index: 26
  LogEntries:
  - Flags: []
    Entry:
$(English $journal26 '      ')- Index: 27
  LogEntries:
  - Flags: []
    Entry:
$(English $journal27 '      ')- Index: 28
  LogEntries:
  - Flags: []
    Entry:
$(English $journal28 '      ')- Index: 30
  LogEntries:
  - Flags: []
    Entry:
$(English $journal30 '      ')- Index: 32
  LogEntries:
  - Flags: []
    Entry:
$(English $journal32 '      ')- Index: 40
  LogEntries:
  - Flags: []
    Entry:
$(English $journal40 '      ')- Index: 42
  LogEntries:
  - Flags: []
    Entry:
$(English $journal42 '      ')- Index: 44
  LogEntries:
  - Flags: []
    Entry:
$(English $journal44 '      ')- Index: 45
  LogEntries:
  - Flags: []
- Index: 46
- Index: 48
  LogEntries:
  - Flags: []
- Index: 50
  LogEntries:
  - Flags:
    - CompleteQuest
    Entry:
$(English $journal50 '      ')Objectives:
- Index: 10
  Flags: []
  DisplayText:
$(English $objective10 '    ')  Targets:
  - {}
- Index: 20
  Flags: []
  DisplayText:
$(English $objective20 '    ')  Targets:
  - AliasID: 5
- Index: 22
  Flags: []
  DisplayText:
$(English $objective22 '    ')  Targets:
  - AliasID: 6
- Index: 23
  Flags: []
  DisplayText:
$(English $objective23 '    ')  Targets:
  - AliasID: 6
- Index: 24
  Flags: []
  DisplayText:
$(English $objective24 '    ')  Targets:
  - AliasID: 6
- Index: 25
  Flags: []
  DisplayText:
$(English $objective25 '    ')  Targets:
  - AliasID: 6
- Index: 26
  Flags: []
  DisplayText:
$(English $objective26 '    ')  Targets:
  - AliasID: 6
- Index: 27
  Flags: []
  DisplayText:
$(English $objective27 '    ')  Targets:
  - AliasID: 6
- Index: 28
  Flags: []
  DisplayText:
$(English $objective28 '    ')  Targets:
  - AliasID: 6
- Index: 30
  Flags: []
  DisplayText:
$(English $objective30 '    ')- Index: 32
  Flags: []
  DisplayText:
$(English $objective32 '    ')  Targets:
  - AliasID: 6
- Index: 40
  Flags: []
  DisplayText:
$(English $objective40 '    ')  Targets:
  - AliasID: 1
- Index: 42
  Flags: []
  DisplayText:
$(English $objective42 '    ')- Index: 44
  Flags: []
  DisplayText:
$(English $objective44 '    ')  Targets:
  - AliasID: 1
- Index: 48
  Flags: []
  DisplayText:
$(English $objective48 '    ')  Targets:
  - AliasID: 1
NextAliasID: 7
Aliases:
- Name: Monastery
  Flags:
  - AllowDisabled
  ForcedReference: $fkMonastery
  VoiceTypes: Null
- ID: 1
  Name: Talia
  Flags:
  - AllowDisabled
  ForcedReference: $fkTaliaRef
  VoiceTypes: Null
- ID: 2
  Name: Inscription
  Flags:
  - AllowDisabled
  ForcedReference: $(Fk $ID.WallRef)
  VoiceTypes: Null
- ID: 4
  Name: Letter
  Flags:
  - Optional
  VoiceTypes: Null
- ID: 5
  Name: Note
  Flags:
  - AllowDisabled
  ForcedReference: $(Fk $ID.NoteRef)
  VoiceTypes: Null
- ID: 6
  Name: Abbot
  Flags:
  - Optional
  - AllowDisabled
  - AllowDead
  ForcedReference: $(Fk $ID.AbbotMarker)
  VoiceTypes: Null

"@ -replace "`r`n", "`n"
# The alias property and the quest-object alias have the shape SureAI's MQ11b uses.
$mq11b = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Quests' '02EBAB')
if ($mq11b -notmatch '(?m)^      Object: 02EBAB:Skyrim\.esm\n      Alias: \d+$' -or $mq11b -notmatch '(?m)^  Flags:\n  - QuestObject$') { throw 'MQ11b no longer shows the alias property or QuestObject shape' }
# Same skeleton as Light Magic's quest, which is the one seen working in game.
$sfl = Read-Text (Join-Path $tree "Quests\_SFL_SunfiresLight - 000A47_$ESP.yaml")
foreach ($key in 'VirtualMachineAdapter', 'Name', 'Flags', 'Priority', 'Filter', 'Stages', 'Objectives', 'NextAliasID', 'Aliases') {
  if (($sfl -match "(?m)^${key}:") -ne ($quest -match "(?m)^${key}:")) { throw "the quest and _SFL_SunfiresLight differ in key $key" }
}
Write-Text (Join-Path $tree ('Quests\_TSC_SilentCloister - {0:X6}_{1}.yaml' -f $q, $ESP)) ($quest.TrimEnd("`n") + "`n")

# ---------------------------------------------------------------- the ask: she speaks first
# SureAI's force-greet archetype (the Duneville gate guard): a Blocking branch whose starting
# topic has no prompt and is named by the ForceGreet package (08); its infos carry the Global the
# package is conditioned on and IsInDialogueWithPlayer, and a fragment sets the Global
# (GuardDialogue_Guard_Blocking 14CF14, topic 14C9EC, infos 14CB63/14CB64, _00E_Duenenhaim_GuardFG_Done).
# Here the Global goes to 1 as her line BEGINS. From then on the Blocking branch is dead and the
# top-level "You asked for my help." re-opens the same ask, for a player who walked away or declined.
$stage = { param([string]$op, [int]$v) Cond-Stage $tsc $op $v }
$guardBranch = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'DialogBranches' '14CF14')
if (($guardBranch -replace '(?m)^(FormKey|EditorID|Version2|Quest|StartingTopic): .*\n', '') -ne "Category: Player`nFlags:`n- Blocking`n") { throw 'GuardDialogue_Guard_Blocking changed shape' }
$guardTopicDir = Join-Path $ref 'Skyrim\DialogTopics\GuardDialogue_Guard_BlockingTopic - 14C9EC_Skyrim.esm'
if (((Read-Text (Join-Path $guardTopicDir 'RecordData.yaml')) -replace '(?m)^(FormKey|EditorID|Version2|Branch|Quest): .*\n', '') -ne "SubtypeName: CUST`n") { throw 'GuardDialogue_Guard_BlockingTopic changed shape' }
if ((Read-Text (Join-Path $guardTopicDir 'Responses\14CB63_Skyrim.esm.yaml')) -notmatch 'MutagenObjectType: IsInDialogueWithPlayerConditionData\n  ComparisonValue: 1\n') { throw 'the guard force-greet info no longer checks IsInDialogueWithPlayer' }
$asked = Fk $ID.AskedGlobal
$askOpen = $isTalia + $inducted + $mq11bDone + (& $stage 'LessThan' 10)
$notPurge = Cond 'GetQuestRunningConditionData' @("Quest: $fkMQ17") '' 0
$inDialogue = Cond 'IsInDialogueWithPlayerConditionData' @() '' 1
Write-Branch $ID.AskBranch '_TSC_Cloister_Ask' $q $ID.AskTopic 'Blocking'
Write-Info (Write-PlayerTopic $ID.AskTopic '_TSC_Cloister_AskTopic' '' $ID.AskBranch $q) $ID.AskInfo (Info-Text $ID.AskInfo $greetLines ($askOpen + (Cond-Global $asked 0) + $notPurge + $inDialogue) 'Null' '' @($ID.WantTopic) @{ Script = '_TSC_TIF_CloisterAsked'; When = 'OnBegin'; Props = @(@{ Name = 'Asked'; Object = $asked }) })
Write-Info (Write-PlayerTopic $ID.WantTopic '_TSC_Cloister_WantTopic' $wantPrompt $ID.AskBranch $q) $ID.WantInfo (Info-Text $ID.WantInfo $wantLines ($isTalia + (& $stage 'LessThan' 10)) 'Null' '' @($ID.AcceptTopic, $ID.DeclineTopic))
Write-Info (Write-PlayerTopic $ID.AcceptTopic '_TSC_Cloister_AcceptTopic' $acceptPrompt $ID.AskBranch $q) $ID.AcceptInfo (Info-Text $ID.AcceptInfo $acceptLines ($isTalia + (& $stage 'LessThan' 10)) 'Null' '' @() @{ Script = '_TSC_TIF_CloisterAccept'; When = 'OnEnd' })
Write-Info (Write-PlayerTopic $ID.DeclineTopic '_TSC_Cloister_DeclineTopic' $declinePrompt $ID.AskBranch $q) $ID.DeclineInfo (Info-Text $ID.DeclineInfo $declineLines ($isTalia + (& $stage 'LessThan' 10)))
# The same three lines under a prompt of their own, once she has asked.
Write-Branch $ID.ReaskBranch '_TSC_Cloister_Reask' $q $ID.ReaskTopic
Write-Info (Write-PlayerTopic $ID.ReaskTopic '_TSC_Cloister_ReaskTopic' $reaskPrompt $ID.ReaskBranch $q) $ID.ReaskInfo (Info-Text $ID.ReaskInfo $wantLines ($askOpen + (Cond-Global $asked 1)) 'Null' '' @($ID.AcceptTopic, $ID.DeclineTopic))

# ---------------------------------------------------------------- the quest's Hellos (one topic)
$qHello = Write-BarkTopic $ID.QuestHello '_TSC_Cloister_Hello' $q 'Misc' 'Hello' 'HELO'
Write-Info $qHello $ID.HelloAway (Info-Text $ID.HelloAway @($helloAway) ($isTalia + (& $stage 'GreaterThanOrEqualTo' 10) + (& $stage 'LessThan' 28)))
Write-Info $qHello $ID.HelloFound (Info-Text $ID.HelloFound @($helloFound) ($isTalia + (& $stage 'GreaterThanOrEqualTo' 28) + (& $stage 'LessThan' 40)) (Fk $ID.HelloAway))
Write-Info $qHello $ID.HelloReading (Info-Text $ID.HelloReading @($helloReading) ($isTalia + (& $stage '' 42)) (Fk $ID.HelloFound))
Write-Info $qHello $ID.HelloReady (Info-Text $ID.HelloReady @($helloReady) ($isTalia + (& $stage '' 44)) (Fk $ID.HelloReading))
Write-Info $qHello $ID.HelloDone (Info-Text $ID.HelloDone @($helloDone) ($isTalia + (& $stage '' 48)) (Fk $ID.HelloReady))

# ---------------------------------------------------------------- the hand-in (stage 40)
# "I've been to the monastery." -> "Maren is dead. ... She wrote you this." (she takes the letter
# as the line BEGINS) -> "... I finished the copy." (she takes the rubbing; stage 42, her day). The two choices are told apart by whether the player still holds the letter, so one who
# left half way is offered only the second.
$at40 = $isTalia + (& $stage '' 40)
$inShop = Cond 'GetInCellConditionData' @("Cell: $fkShopCell") '' 1
$hasPieces = (Cond-PlayerHas (Fk $ID.Rubbing) 'GreaterThanOrEqualTo' 1)
Write-Branch $ID.HandInBranch '_TSC_Cloister_HandIn' $q $ID.HandInTopic
Write-Info (Write-PlayerTopic $ID.HandInTopic '_TSC_Cloister_HandInTopic' $handInPrompt $ID.HandInBranch $q) $ID.HandInInfo (Info-Text $ID.HandInInfo $handInLines ($at40 + $inShop + $hasPieces) 'Null' '' @($ID.SisterYesTopic, $ID.PiecesTopic))
Write-Info (Write-PlayerTopic $ID.SisterYesTopic '_TSC_Cloister_LetterTopic' $sisterYesPrompt $ID.HandInBranch $q) $ID.SisterYesInfo (Info-Text $ID.SisterYesInfo $sisterYesLines ($at40 + (Cond-PlayerHas (Fk $ID.Letter) 'GreaterThanOrEqualTo' 1)) 'Null' '' @($ID.PiecesTopic) @{ Script = '_TSC_TIF_CloisterLetter'; When = 'OnBegin' })
Write-Info (Write-PlayerTopic $ID.PiecesTopic '_TSC_Cloister_PiecesTopic' $piecesPrompt $ID.HandInBranch $q) $ID.PiecesInfo (Info-Text $ID.PiecesInfo $piecesLines ($at40 + (Cond-PlayerHas (Fk $ID.Letter) '' 0) + $hasPieces) 'Null' '' @() @{ Script = '_TSC_TIF_CloisterHandIn'; When = 'OnEnd'; Props = @(@{ Name = 'Rubbing'; Object = (Fk $ID.Rubbing) }) })

# ---------------------------------------------------------------- a day later (stage 44)
# "Is it the cure?" -> "I'm sorry. Was it all for nothing?" -> the scene at her table (stage 45).
# In her shop only, like the hand-in: that is where the table is.
$at44 = $isTalia + (& $stage '' 44) + $inShop
Write-Branch $ID.CureBranch '_TSC_Cloister_Cure' $q $ID.CureTopic
Write-Info (Write-PlayerTopic $ID.CureTopic '_TSC_Cloister_CureTopic' $curePrompt $ID.CureBranch $q) $ID.CureInfo (Info-Text $ID.CureInfo $cureLines $at44 'Null' '' @($ID.SorryTopic))
Write-Info (Write-PlayerTopic $ID.SorryTopic '_TSC_Cloister_SorryTopic' $sorryPrompt $ID.CureBranch $q) $ID.SorryInfo (Info-Text $ID.SorryInfo $sorryLines $at44 'Null' '' @() @{ Script = '_TSC_TIF_CloisterTry'; When = 'OnEnd' })

# ---------------------------------------------------------------- after the cast, and the three tomes
$at48 = $isTalia + (& $stage '' 48)
Write-Branch $ID.ResultBranch '_TSC_Cloister_Result' $q $ID.ResultTopic
Write-Info (Write-PlayerTopic $ID.ResultTopic '_TSC_Cloister_ResultTopic' $resultPrompt $ID.ResultBranch $q) $ID.ResultInfo (Info-Text $ID.ResultInfo $resultLines $at48 'Null' '' @($rewards | ForEach-Object { $_.Topic }))
$masterList = Read-Text (Join-Path $tree ('LeveledItems\_TSC_Talia_MasterTomes - {0:X6}_{1}.yaml' -f $ID.MasterStock, $ESP))
foreach ($rw in $rewards) {
  $book = @(Get-ChildItem -LiteralPath (Join-Path $ref 'Skyrim\Books') -Filter "$($rw.TomeEdid) - *"); if ($book.Count -ne 1) { throw "no single Book $($rw.TomeEdid)" }
  $rw.Tome = [regex]::Match($book[0].Name, ' - ([0-9A-F]{6})_').Groups[1].Value + ':Skyrim.esm'
  if (-not $masterList.Contains("Reference: $($rw.Tome)`n")) { throw "$($rw.TomeEdid) is not one of the eleven Master tomes on her shelf" }
  $props = @(@{ Name = 'MasterStockChanceNone'; Object = (Fk $ID.MasterGlobal) }, @{ Name = 'MasterTomes'; Object = (Fk $ID.MasterStock) }, @{ Name = 'MerchantChest'; Object = (Fk $ID.ChestRef) }, @{ Name = 'Tome'; Object = $rw.Tome })
  Write-Info (Write-PlayerTopic $rw.Topic $rw.Edid $rw.Prompt $ID.ResultBranch $q) $rw.Info (Info-Text $rw.Info $rewardLines $at48 'Null' '' @() @{ Script = '_TSC_TIF_CloisterReward'; When = 'OnEnd'; Props = $props })
}

# ---------------------------------------------------------------- what the player carries
function Misc-Item([string]$srcHex, [string]$srcEdid, [int]$id, [string]$edid, [string]$name, [string]$script) {
  # A NEW record on the template of Enderal's own, so who else overrides the template is no matter.
  $t = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'MiscItems' $srcHex)
  $t = Sub $t "^FormKey: ${srcHex}:Skyrim\.esm$" "FormKey: $(Fk $id)"
  $t = Sub $t "^EditorID: ${srcEdid}$" "EditorID: $edid"
  $t = Sub $t '^Version2: \d+\n' ''
  $t = [regex]::Replace($t, '(?ms)^VirtualMachineAdapter:\n.*?(?=^ObjectBounds:)', '')
  $t = Sub $t '(?s)^Name:\n(?:  [^\n]*\n)*' "Name:`n$(English $name '  ')"
  $t = [regex]::Replace($t, '(?m)^Value: \d+\n', '')          # worth nothing to a merchant
  if ($script) { $t = Sub $t "^(EditorID: ${edid}\n)" "`$1VirtualMachineAdapter:`n  Scripts:`n  - Name: $script`n    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: CloisterQuest`n      Object: $tsc`n" }
  if ($t -notmatch '(?m)^Model:\n  File: \S') { throw "$srcEdid has no model" }
  Write-Text (Join-Path $tree ('MiscItems\{0} - {1:X6}_{2}.yaml' -f $edid, $id, $ESP)) $t
}
# Given with the letter (the quest script), no longer by Talia.
Misc-Item '033761' 'PaperRoll' $ID.Paper '_TSC_PaperAndCharcoal' $paperName ''
# SureAI's own "Old Parchment" of MQ07b: the rubbing model. Its quest-shader script is dropped.
Misc-Item '0A8E93' '_00E_MQ07AlteSteintafel' $ID.Rubbing '_TSC_InscriptionRubbing' $rubbingName ''

# The Unsent Letter: the shape of EAM's own notes (its "Dal'Ran's Note" 0BA76D).
$noteSrc = Read-Text (Find-Record $eamTree 'Books' '0BA76D')
if ($noteSrc -notmatch "(?m)^  Value: Dal'Ran's Note$" -or $noteSrc -match '(?m)^VirtualMachineAdapter:') { throw "EAM's 0BA76D is no longer the scriptless Dal'Ran's Note" }
$letter = Sub $noteSrc "^FormKey: 0BA76D:$([regex]::Escape($EAM))$" "FormKey: $(Fk $ID.Letter)"
$letter = Sub $letter '^EditorID: _00E_Notizblatt_EAMdocksnote$' 'EditorID: _TSC_UnsentLetter'
$letter = Sub $letter "^  Value: Dal'Ran's Note$" "  Value: $letterName"
foreach ($p in $letterParagraphs) { if ($p -match '["\\]') { throw "quote or backslash in the letter: $p" } }
# The handwritten font, as the journal has it. Spliced with .Replace, not Sub: the text carries $.
$letter = Sub $letter '^  Value: "Magisters and novices went mad[^\n]*"$' '  Value: @@LETTER@@'
$letter = $letter.Replace('@@LETTER@@', '"<p align=\"left\"><font face=\"$HandwrittenFont\">\r\n' + ($letterParagraphs -join '\r\n\r\n') + '"')
if (-not $letter.Contains('$HandwrittenFont') -or $letter.Contains('@@LETTER@@')) { throw 'the note for Talia was not written' }
# `_TSC_Letter` reports a read or a pick-up to the quest (the archetype is SureAI's
# _00E_SetStageOnRead, an ObjectReference script on the book itself).
$letter = Sub $letter '^(EditorID: _TSC_UnsentLetter\n)' "`$1VirtualMachineAdapter:`n  Scripts:`n  - Name: _TSC_Letter`n    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: CloisterQuest`n      Object: $tsc`n"
Write-Text (Join-Path $tree ('Books\_TSC_UnsentLetter - {0:X6}_{1}.yaml' -f $ID.Letter, $ESP)) $letter
# Maren's Journal (it was "Maren's Note" until 2026-12-20; the EditorID and the script keep that
# name, so a save that already holds the book keeps its script instance). The shape, the journal
# model and the handwritten font are those of EAM's own "Novice Diary" 01D836, itself a copy of
# SureAI's _00E_LostNoblemansDiary_02.
foreach ($p in $noteParagraphs) { if ($p -match '["\\$]') { throw "quote, backslash or dollar in the journal: $p" } }
$words = (($noteParagraphs -join ' ') -split '\s+').Count
if ($words -lt 350 -or $words -gt 500) { throw "the journal has $words words; it should have 350 to 500" }
$diary = Read-Text (Find-Record $eamTree 'Books' '01D836')
if ($diary -notmatch '(?m)^  File: Clutter\\Books\\JournalThirst02\.nif$' -or $diary -match '(?m)^VirtualMachineAdapter:') { throw "EAM's Novice Diary 01D836 changed model or gained a script" }
$mnote = Sub $diary "^FormKey: 01D836:$([regex]::Escape($EAM))$" "FormKey: $(Fk $ID.Note)"
$mnote = Sub $mnote '^EditorID: _00E_LostNoblemansDiary_02_EAMnovice$' 'EditorID: _TSC_MarenNote'
$mnote = Sub $mnote '^  Value: Novice Diary$' "  Value: $noteName"
# Spliced by position, not with Sub: the text carries the $HandwrittenFont token.
$bt = [regex]::Match($mnote, '(?m)^  Value: "<p align=\\"left\\"><font face=\\"\$HandwrittenFont\\">\\r\\n[^\n]*"$')
if (-not $bt.Success) { throw "the Novice Diary's text no longer opens with the handwritten font" }
$mnote = $mnote.Remove($bt.Index, $bt.Length).Insert($bt.Index, '  Value: "<p align=\"left\"><font face=\"$HandwrittenFont\">\r\n' + ($noteParagraphs -join '\r\n\r\n') + '"')
$mnote = Sub $mnote '^(EditorID: _TSC_MarenNote\n)' "`$1VirtualMachineAdapter:`n  Scripts:`n  - Name: _TSC_MarenNote`n    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: CloisterQuest`n      Object: $tsc`n"
Write-Text (Join-Path $tree ('Books\_TSC_MarenNote - {0:X6}_{1}.yaml' -f $ID.Note, $ESP)) $mnote
if (Test-Path -LiteralPath (Join-Path $tree "Books\_00E_Notizblatt_EAMdocksnote - 0BA76D_$EAM.yaml")) { throw "the override of Dal'Ran's Note is still in the tree" }

# ---------------------------------------------------------------- the inscription
$wallBase = Read-Text (Find-Record $eamTree 'Statics' '096F60')
$wb = [regex]::Match($wallBase, '(?m)^ObjectBounds:\n  First: [^\n]+\n  Second: [^\n]+\n'); $wm = [regex]::Match($wallBase, '(?m)^Model:\n  File: [^\n]+\n  Data: [^\n]+\n')
if (-not $wb.Success -or -not $wm.Success) { throw "EAM's wall static 096F60 changed shape" }
$acti = @"
FormKey: $(Fk $ID.WallAct)
EditorID: _TSC_InscriptionAct
VirtualMachineAdapter:
  Scripts:
  - Name: _TSC_Inscription
    Properties:
    - MutagenObjectType: ScriptObjectProperty
      Name: CloisterQuest
      Object: $tsc
    - MutagenObjectType: ScriptObjectProperty
      Name: Paper
      Object: $(Fk $ID.Paper)
    - MutagenObjectType: ScriptObjectProperty
      Name: Rubbing
      Object: $(Fk $ID.Rubbing)
$($wb.Value)Name:
$(English $wallName '  ')$($wm.Value)MarkerColor: '#00CC4C33'
ActivateTextOverride:
$(English $wallVerb '  ')Flags: []

"@ -replace "`r`n", "`n"
$sflActi = Read-Text (Join-Path $tree "Activators\_SFL_SunfireCrystalAct - 000A4F_$ESP.yaml")
$keysOf = { param([string]$t) @([regex]::Matches($t, '(?m)^([A-Za-z0-9]+):') | ForEach-Object { $_.Groups[1].Value }) -join ' ' }
if ((& $keysOf $acti) -ne (& $keysOf $sflActi)) { throw 'the activator and _SFL_SunfireCrystalAct differ in shape' }
Write-Text (Join-Path $tree ('Activators\_TSC_InscriptionAct - {0:X6}_{1}.yaml' -f $ID.WallAct, $ESP)) ($acti.TrimEnd("`n") + "`n")

# ---------------------------------------------------------------- refs in EAM's cells
function Eam-Cell([string]$edid) {
  $d = @(Get-ChildItem -LiteralPath (Join-Path $eamTree 'Cells') -Recurse -Directory -Filter "$edid - *"); if ($d.Count -ne 1) { throw "no single EAM cell $edid" }
  $hex = [regex]::Match($d[0].Name, ' - ([0-9A-F]{6})_').Groups[1].Value
  foreach ($m in (Get-ChildItem (Join-Path $repo 'reference\mods') -Directory | Where-Object { $_.Name -ne 'EAM' })) {
    if (Get-ChildItem -LiteralPath $m.FullName -Recurse -Directory -Filter "*${hex}_$EAM*" -ErrorAction SilentlyContinue) { throw "$($m.Name) also carries cell $edid" }
  }
  @{ File = (Join-Path $d[0].FullName 'RecordData.yaml'); Out = (Join-Path $tree ($d[0].FullName.Substring($eamTree.Length + 1) + '\RecordData.yaml')) }
}
function Ref-Of([string]$cellText, [string]$hex) {
  $m = [regex]::Match($cellText, "(?m)^- MutagenObjectType: \w+\n  FormKey: ${hex}:$([regex]::Escape($EAM))\n(?:  [^\n]*\n|    [^\n]*\n)*?  Placement:\n    Position: ([^,]+), ([^,]+), ([^\n]+)\n(?:    Rotation: ([^\n]+)\n)?(?:  MajorFlags:\n(?:  - [^\n]+\n)+)?")
  if (-not $m.Success) { throw "EAM ref $hex not found" }
  @{ Text = $m.Value; X = [double]::Parse($m.Groups[1].Value, $inv); Y = [double]::Parse($m.Groups[2].Value, $inv); Z = [double]::Parse($m.Groups[3].Value, $inv); Pos = "$($m.Groups[1].Value), $($m.Groups[2].Value), $($m.Groups[3].Value)"; Rot = $m.Groups[4].Value }
}

# -- the wall, in the Ancient Chamber
$ritual = Eam-Cell 'EAMritual'; $ritualText = Read-Text $ritual.File
$wall = Ref-Of $ritualText '08C8BC'
if ($wall.Text -notmatch "(?m)^  Base: 096F60:$([regex]::Escape($EAM))$" -or $wall.Text -match '(?m)^  Scale:') { throw 'EAM wall 08C8BC changed base or gained a scale' }
# The origin must be on the side the player stands on, or a smaller copy would sit BEHIND the static.
if ($null -eq (Navmesh-Height $ritual.File $wall.X $wall.Y)) { throw "the wall's origin is not on the chamber's navmesh: check which way a scaled copy moves" }
$WALLSCALE = 0.98
# THE WAY DOWN (round 7). EAM's Ancient Chamber has three navmeshes and no links between them: the
# ledge the cabinet's door lands on (z ~6690), a step below it (z ~6480), and the chamber itself
# (up to z ~6321), which holds the wall and is one connected piece (2452 of its 2456 triangles,
# checked 2026-12-20). A quest target the engine cannot reach on the navmesh is led to through a
# load door instead, so with the marker on the wall the player on the ledge was sent back out
# through the cabinet (seen in game). Markers of our own on the ledge were led the same way (seen in game): the
# islands carry no door links in EAM's navmesh info, so nothing on them can be routed to. So while
# the player is above z 6400 the script shows no marker at all, and below it the marker is on the wall.
$boxes = @(foreach ($bm in [regex]::Matches((Read-Text $ritual.File), '(?m)^    Min: ([^,]+), ([^,]+), ([^\n]+)\n    Max: ([^,]+), ([^,]+), ([^\n]+)$')) { ,@(1..6 | ForEach-Object { [double]::Parse($bm.Groups[$_].Value, $inv) }) })
if ($boxes.Count -ne 3) { throw "the Ancient Chamber has $($boxes.Count) navmeshes now, not 3: re-check THE WAY DOWN" }
$boxes = @($boxes | Sort-Object { $_[5] })
if ($boxes[0][5] -ge 6400 -or $boxes[1][2] -le 6400 -or $boxes[1][5] -ge 6600 -or $boxes[2][2] -le 6600) { throw 'the chamber navmeshes no longer split at z 6400 and 6600, as the quest script assumes' }
$scriptPsc = Read-Text (Join-Path $PSScriptRoot '..\Scripts\source\_TSC_CloisterQuest.psc')
if ($scriptPsc -notmatch '6400\.0') { throw '_TSC_CloisterQuest.psc no longer hides the marker above z 6400 in the chamber' }
Write-Text $ritual.Out ((Cell-Header $ritual.File) + @"
Persistent:
- MutagenObjectType: PlacedObject
  FormKey: $(Fk $ID.WallRef)
  MajorRecordFlagsRaw: 1024
  EditorID: _TSC_InscriptionREF
  SkyrimMajorRecordFlags:
  - 0x400
  Base: $(Fk $ID.WallAct)
  Scale: $WALLSCALE
  Placement:
    Position: $($wall.Pos)
    Rotation: $($wall.Rot)
  MajorFlags:
  - Persistent

"@ -replace "`r`n", "`n")

# -- the Dock Tower: nothing of ours since round 8 (the tablet, then the Ancient Note, are gone; EAM's
# own note lies on the altar as EAM has it). The old override of its cell is removed.
$towerOld = Join-Path $tree "Cells\5\3\EAMlongtower - 0647F3_$EAM"
if (Test-Path -LiteralPath $towerOld) { Remove-Item -LiteralPath $towerOld -Recurse -Force }

# -- the letter, beside her sister in the Dock Storage
$dock = Eam-Cell 'EAMdockshop'; $dockText = Read-Text $dock.File
$corpse = Ref-Of $dockText '0A228B'
if ($corpse.Text -notmatch "(?m)^  Base: 0A228A:$([regex]::Escape($EAM))$" -or $corpse.Text -notmatch '(?m)^  - StartsDead$') { throw 'EAM ref 0A228B is no longer the dead Apothecarius' }
# ---------------------------------------------------------------- THE KEY ORDER (user, 2026-12-20)
# Maren's journal (dormitory) -> Adila's room in the dormitory: the Abbot's Room Key, beside her
# Year 1 diary -> the Abbot's Room: the Chapel Key -> the chapel: the Abbot, who carries the ONLY
# Dock Tower Key -> the Dock Tower -> the Dock Storage: Maren's body carries the ONLY key to the
# dormitory's cabinet -> the Ancient Chamber. EAM records overridden for it, each the whole record
# from EAM with one change, asserted here and again in verify-tsc.ps1:
#   NPC  0BE5E0  the dead Arcanist in the Warmth Room: loses the Abbot's Room Key (his only item)
#   NPC  042F55  the Curarium's Grotesque Apothecarius: loses the Dock Tower Key
#   NPC  0A228A  the dead Apothecarius in the Dock Storage (Maren): gains the cabinet key 043BE5
#   REFR 043BE6  the cabinet key on the Library's upper floor: initially disabled
#   REFR 042F47  the main gate key in Adila's cave: initially disabled (Talia gives it)
#   BOOK 0BA76B  Adila's Scribbled Note in the Ancient Chamber: another text
# The Abbot's Room Key in Adila's room is a ref of ours (RoomKeyRef), on EAM's key record.
function Assert-OnlyEam([string]$hex) {
  foreach ($m in (Get-ChildItem (Join-Path $repo 'reference\mods') -Directory | Where-Object { $_.Name -ne 'EAM' })) {
    if (Get-ChildItem -LiteralPath $m.FullName -Recurse -Filter "*${hex}_$EAM*" -ErrorAction SilentlyContinue) { throw "$($m.Name) also carries EAM's $hex" }
  }
}
function Assert-PlacedOnce([string]$hex) {
  # A change to an NPC record changes every ref of it.
  $uses = 0; foreach ($cf in (Get-ChildItem -LiteralPath $eamTree -Recurse -Filter 'RecordData.yaml')) { $uses += ([regex]::Matches((Read-Text $cf.FullName), "Base: ${hex}:$esc")).Count }
  if ($uses -ne 1) { throw "NPC $hex is placed $uses times, not once" }
}
$itemBlock = { param([string]$hex) "- Item:`n    Item: ${hex}:$EAM`n    Count: 1`n" }
# 1. the Arcanist: no Abbot's Room Key
Assert-OnlyEam '0BE5E0'; Assert-PlacedOnce '0BE5E0'
$arc = Sub $arcanist ('^Items:\n' + [regex]::Escape((& $itemBlock '02B32A'))) ''
if ($arc -match '(?m)^Items:' -or $arc.Contains("02B32A:$EAM")) { throw 'the Arcanist still carries something' }
# ... and touching his body plays the vision of his death (13-visions.ps1). His ghost takes face AND
# voice type from this record through its Traits template, so the voice is set here.
if ($arc -match '(?m)^(VirtualMachineAdapter|Voice):') { throw 'EAM gave the Arcanist a script or a voice' }
$arc = Sub $arc '^ObjectBounds:$' "VirtualMachineAdapter:`n  Scripts:`n  - Name: _TSC_ArcanistBody`n    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: Vision`n      Object: $(Fk $ID.Visions)`nObjectBounds:"
$arc = Sub $arc '^Race:' "Voice: $(Fk $ID.ArcVoice)`nRace:"
Write-Text (Join-Path $tree ('Npcs\' + [IO.Path]::GetFileName((Find-Record $eamTree 'Npcs' '0BE5E0')))) $arc
$roomKeyHolders = @(Get-ChildItem -LiteralPath $eamTree -Recurse -Filter '*.yaml' | Where-Object { $_.Name -notlike "*02B32A_*" -and (Read-Text $_.FullName).Contains("Item: 02B32A:$EAM") })
if ($roomKeyHolders.Count -ne 1) { throw "the Abbot's Room Key is carried by $($roomKeyHolders.Count) records in EAM, not just the Arcanist" }
# 2. the Grotesque Apothecarius: no Dock Tower Key, so the Abbot's is the only one
Assert-OnlyEam '042F55'; Assert-PlacedOnce '042F55'
$gro = Sub $grotesque ([regex]::Escape((& $itemBlock '06D586'))) ''
if ($gro.Contains("06D586:$EAM") -or $gro -notmatch '(?m)^Items:\n- Item:\n') { throw 'the Grotesque Apothecarius kept the Dock Tower Key, or lost everything else' }
Write-Text (Join-Path $tree ('Npcs\' + [IO.Path]::GetFileName((Find-Record $eamTree 'Npcs' '042F55')))) $gro
$towerKeyHolders = @(Get-ChildItem -LiteralPath (Join-Path $eamTree 'Npcs') -Filter '*.yaml' | Where-Object { (Read-Text $_.FullName).Contains("Item: 06D586:$EAM") } | ForEach-Object { [regex]::Match($_.Name, ' - ([0-9A-F]{6})_').Groups[1].Value } | Sort-Object)
if (($towerKeyHolders -join ' ') -ne '042F55 042F5F') { throw "EAM's Dock Tower Key holders changed: $($towerKeyHolders -join ' ')" }
foreach ($g in 'Containers', 'LeveledItems', 'Cells', 'Worldspaces') { foreach ($hf in (Get-ChildItem -LiteralPath (Join-Path $eamTree $g) -Recurse -Filter '*.yaml' -ErrorAction SilentlyContinue)) { if ((Read-Text $hf.FullName) -match "(?m)^\s+(Item|Base): 06D586:$esc$") { throw "a Dock Tower Key also lies in $($hf.Name)" } } }
# 3. Maren's body: the cabinet key, and her Unsent Letter (round 7: on her, not beside her)
Assert-OnlyEam '0A228A'; Assert-PlacedOnce '0A228A'
$marenFile = Find-Record $eamTree 'Npcs' '0A228A'; $maren = Read-Text $marenFile
if ($maren.Contains("043BE5:$EAM")) { throw 'EAM already gives the cabinet key to 0A228A' }
$maren = Sub $maren '^Items:\n' ("Items:`n" + (& $itemBlock '043BE5') + "- Item:`n    Item: $(Fk $ID.Letter)`n    Count: 1`n")
Write-Text (Join-Path $tree ('Npcs\' + [IO.Path]::GetFileName($marenFile))) $maren
# 4. the cabinet key in the Library, beside Adila's Year 2 diary: disabled, so Maren's is the only one
$lib = Eam-Cell 'EAMsmallhouse1'; $libText = Read-Text $lib.File
if ($libText -notmatch '(?m)^  Value: Monastery, Library$') { throw 'EAMsmallhouse1 is no longer the Library' }
$libKey = [regex]::Match($libText, "(?m)^- MutagenObjectType: PlacedObject\n  FormKey: 043BE6:$esc\n(?:  [^\n]*\n|    [^\n]*\n)*?(?=^- MutagenObjectType: |\z)")
if (-not $libKey.Success -or $libKey.Index -lt $libText.IndexOf("`nTemporary:`n") -or ([regex]::Matches($libKey.Value, '(?m)^  Base: ')).Count -ne 1) { throw "EAM's cabinet key ref 043BE6 is not a temporary ref of the Library any more" }
$cabKeyPlaced = 0; foreach ($cf in (Get-ChildItem -LiteralPath $eamTree -Recurse -Filter 'RecordData.yaml')) { $cabKeyPlaced += ([regex]::Matches((Read-Text $cf.FullName), "Base: 043BE5:$esc")).Count }
if ($cabKeyPlaced -ne 1) { throw "the cabinet key is placed $cabKeyPlaced times in EAM, not once" }
$libKeyOff = Sub $libKey.Value '^  MajorRecordFlagsRaw: 536870912\n  SkyrimMajorRecordFlags:\n  - 0x20000000\n' "  MajorRecordFlagsRaw: 536872960`n  SkyrimMajorRecordFlags:`n  - 0x20000000`n  - InitiallyDisabled`n"
if ($libKeyOff -match '(?m)^  MajorFlags:' -or $libKeyOff -notmatch '(?m)^    Rotation: [^\n]+\n$') { throw 'the Library key ref changed shape' }
$libKeyOff += "  MajorFlags:`n  - InitiallyDisabled`n"
Write-Text $lib.Out ((Cell-Header $lib.File) + "Temporary:`n" + $libKeyOff)
# 5. the main gate's key in Adila's cave: disabled, because Talia gives it with stage 10 (user,
# 2026-12-24; Started() in the quest script). The cell is base Enderal's, so its header is taken
# from there (EAM changes nothing in it but the languages of the name).
if ((Read-Text (Find-Record $eamTree 'Keys' '042F45')) -notmatch '(?m)^  Value: Monastery, Maingate Key$') { throw '042F45 is no longer the main gate key' }
$gateHolders = 0; foreach ($hf in (Get-ChildItem -LiteralPath $eamTree -Recurse -Filter '*.yaml')) { $gateHolders += ([regex]::Matches((Read-Text $hf.FullName), "(?m)^\s+(Item|Base): 042F45:$esc$")).Count }
if ($gateHolders -ne 1) { throw "the main gate key is handed out $gateHolders times in EAM, not once" }
Assert-NotOverridden '04B25D' 'Skyrim.esm' @('EAM')
$caveRel = 'Cells\5\0\MQ11AdilasCave - 04B25D_Skyrim.esm\RecordData.yaml'
$gateRef = [regex]::Match((Read-Text (Join-Path $eamTree $caveRel)), "(?m)^- MutagenObjectType: PlacedObject\n  FormKey: 042F47:$esc\n(?:  [^\n]*\n)*")
if (-not $gateRef.Success -or -not $gateRef.Value.Contains("  Base: 042F45:$EAM`n")) { throw 'EAM ref 042F47 is no longer the main gate key in the cave' }
$gateOff = Sub $gateRef.Value '^  MajorRecordFlagsRaw: 536870912\n  SkyrimMajorRecordFlags:\n  - 0x20000000\n' "  MajorRecordFlagsRaw: 536872960`n  SkyrimMajorRecordFlags:`n  - 0x20000000`n  - InitiallyDisabled`n"
Write-Text (Join-Path $tree $caveRel) ((Cell-Header (Join-Path (Join-Path $ref 'Skyrim') $caveRel)) + "Temporary:`n" + $gateOff + "  MajorFlags:`n  - InitiallyDisabled`n")
if ((Read-Text (Join-Path $PSScriptRoot '..\Scripts\source\_TSC_CloisterQuest.psc')) -notmatch [regex]::Escape("GetFormFromFile(0x042F45, `"$EAM`")")) { throw '_TSC_CloisterQuest.psc no longer hands out the main gate key' }
# 6. Adila's note in the Ancient Chamber: EAM's record with another text, in her diaries' font
Assert-OnlyEam '0BA76B'
$adilaFile = Find-Record $eamTree 'Books' '0BA76B'; $adila = Read-Text $adilaFile
foreach ($p in $adilaParagraphs) { if ($p -match '["\\]') { throw "quote or backslash in Adila's note: $p" } }
$adila = Sub $adila '^BookText:\n(?:  [^\n]*\n|\n)+(?=PickUpSound:)' "BookText:`n  TargetLanguage: English`n  Value: @@ADILA@@`n"
$adila = $adila.Replace('@@ADILA@@', '"<p align=\"left\"><font face=\"$HandwrittenFont\">\r\n' + ($adilaParagraphs -join '\r\n\r\n') + '"')
if (-not $adila.Contains('\r\nMaren,\r\n') -or $adila.Contains('@@ADILA@@')) { throw "Adila's note was not written" }
Write-Text (Join-Path $tree ('Books\' + [IO.Path]::GetFileName($adilaFile))) $adila
# Where the Abbot's Room Key goes: as far from Adila's Year 1 diary, and turned the same, as EAM's
# cabinet key lies from her Year 2 diary. Both diaries are turned alike, so the offset carries over.
$year2 = Ref-Of $libText '02B31C'
$libKeyAt = Ref-Of $libText '043BE6'
if ($year2.Text -notmatch "(?m)^  Base: 02B31B:$esc$") { throw "02B31C is no longer Adila's Year 2 diary" }
$locks = 0; foreach ($cf in (Get-ChildItem -LiteralPath $eamTree -Recurse -Filter 'RecordData.yaml')) { $locks += ([regex]::Matches((Read-Text $cf.FullName), "    Key: 043BE5:$esc")).Count }
$dormSrc = Read-Text (Eam-Cell 'EAMdormitory').File
if ($locks -ne 1 -or $dormSrc -notmatch "(?m)^  FormKey: 0148CA:$esc\n(?:  [^\n]*\n|    [^\n]*\n)*?    Key: 043BE5:$esc\n") { throw 'key 043BE5 no longer opens exactly the cabinet panel 0148CA' }
# What the quest script looks up by FormID from stage 26 on, and what each must be.
$scriptText = Read-Text (Join-Path $PSScriptRoot '..\Scripts\source\_TSC_CloisterQuest.psc')
foreach ($lookup in '0x0647F3', '0x066ED3', '0x066ED2', '0x064801', '0x063AF7', '0x043BE5', '0x02B32A', '0x0A228B', '0x02B320', '0x02B31F', '0x00220A') { if (-not $scriptText.Contains("GetFormFromFile($lookup, ")) { throw "_TSC_CloisterQuest.psc no longer looks up $lookup" } }
if (-not $scriptText.Contains(('GetFormFromFile(0x{0:X3}, "{1}")' -f $ID.WallRef, $ESP))) { throw '_TSC_CloisterQuest.psc no longer looks up the wall activator by its FormID' }
foreach ($mine in 'RoomKeyRef', 'ChapelKeyMarker', 'MarenMarker', 'Year3Marker') { if (-not $scriptText.Contains(('GetFormFromFile(0x{0:X3}, "{1}")' -f $ID[$mine], $ESP))) { throw "_TSC_CloisterQuest.psc no longer looks up $mine by its FormID" } }
foreach ($pair in @(@('064801', '06480D', 'EAMlongtower'), @('066ED2', '066EDE', 'EAMdockshop'))) {
  $dm = [regex]::Match($eamVyn, "(?m)^    FormKey: $($pair[0]):$esc\n(?:    [^\n]*\n)*?    TeleportDestination:\n      Door: $($pair[1]):$esc\n")
  if (-not $dm.Success -or $dm.Index -lt $eamVyn.IndexOf("`n  Persistent:`n") -or (Read-Text (Eam-Cell $pair[2]).File) -notmatch "(?m)^  FormKey: $($pair[1]):$esc$") { throw "EAM's outer door $($pair[0]) no longer leads into $($pair[2])" }
}
if ($dormSrc -notmatch "(?m)^  FormKey: 09223E:$esc\n(?:  [^\n]*\n)*?  TeleportDestination:\n    Door: 08C940:$esc\n" -or $ritualText -notmatch "(?m)^  FormKey: 08C940:$esc$") { throw 'the door 09223E behind the cabinet no longer leads into the Ancient Chamber' }

# Her letter is on her body (round 7), with her key: no ref of ours lies beside her any more.
# The body is EAM's own ref, untouched. From 2026-12-24 to 26 it was initially disabled behind an
# enable parent that the quest script enabled at stage 26: in game she was missing on the first
# visit and naked after a reload. Do not switch this corpse. The docks can be reached by water, so
# the Dock Storage's only door needs the Dock Tower Key instead (NO SHORT CUTS, below).
Write-Text $dock.Out (((Cell-Header $dock.File) + @"
Persistent:
- MutagenObjectType: PlacedObject
  FormKey: $(Fk $ID.MarenMarker)
  MajorRecordFlagsRaw: 1024
  EditorID: _TSC_MarenMarker
  SkyrimMajorRecordFlags:
  - 0x400
  Base: 00003B:Skyrim.esm
  Placement:
    Position: $($corpse.Pos)
  MajorFlags:
  - Persistent

"@ -replace "`r`n", "`n").TrimEnd("`n") + "`n")
# ---------------------------------------------------------------- NO SHORT CUTS (user, 2026-12-24)
# Every door of the Abbot's Room needs his key and every door of the chapel needs a chapel key.
# EAM leaves 01130A pickable (Expert; its outside is reachable from the courtyard) and 00B516,
# 00F97B and 00F97D without a lock. Each is EAM's ref with only its lock changed. The lock sits on
# the inside half of the pair, as on EAM's own 00F968 and 005A0A. Nobody can be shut in: whoever
# is inside came in with the key.
$lockOf = { param([string]$hex) "  Lock:`n    Level: 255`n    Unused: 0x000000`n    Key: ${hex}:$EAM`n    Unused2: 0x0000000000000000000000`n" }
function Door-Ref([string]$cellText, [string]$hex) {
  $m = [regex]::Match($cellText, "(?m)^- MutagenObjectType: PlacedObject\n  FormKey: ${hex}:$esc\n(?:  [^\n]*\n)+")
  if (-not $m.Success -or $m.Index -gt $cellText.IndexOf("`nTemporary:`n") -or $m.Value -notmatch '(?m)^  TeleportDestination:$') { throw "EAM's door $hex is not a persistent load door any more" }
  $m.Value
}
function Add-Persistent([string]$cellOut, [string]$refs) { Write-Text $cellOut (Sub (Read-Text $cellOut) '^Persistent:\n' "Persistent:`n$refs") }
$pick = Door-Ref $abbotRoom '01130A'
$pick = Sub $pick '^    Level: Expert\n' "    Level: 255`n"
$bare = Door-Ref $abbotRoom '00B516'; if ($bare -match '(?m)^  Lock:') { throw '00B516 has a lock now' }
Add-Persistent (Join-Path $tree "Cells\7\5\EAMabbotroom - 0022FD_$EAM\RecordData.yaml") ($pick + (Sub $bare '^  Placement:\n' ((& $lockOf '02B32A') + "  Placement:`n")))
$upper = ''
foreach ($h in '00F97B', '00F97D') { $dr = Door-Ref $chapelText $h; if ($dr -match '(?m)^  Lock:') { throw "$h has a lock now" }; $upper += Sub $dr '^  Placement:\n' ((& $lockOf '02B330') + "  Placement:`n") }
Add-Persistent (Join-Path $tree "Cells\5\1\EAMchapel - 00145F_$EAM\RecordData.yaml") $upper
$store = Door-Ref $dockText '066EDE'; if ($store -match '(?m)^  Lock:') { throw '066EDE has a lock now' }
Add-Persistent $dock.Out (Sub $store '^  Placement:\n' ((& $lockOf '06D586') + "  Placement:`n"))
# THE MARKER ON MAREN (objective 27, alias 6). Her body 0A228B is a temporary ref, so from the Dock
# Tower the alias holds our XMarker on the same spot (persistent, so it leads there through the
# Dock Storage's one door); once the player is in the Dock Storage the script moves it onto her.
if ($dockText -match '(?m)^  TeleportDestination:\n(?:.*\n)*?  TeleportDestination:\n') { throw 'the Dock Storage has more than one door now: the marker could lead through the wrong one' }

# -- Maren's journal, in the dormitory: on the thin table 01139A by the bed 011374 on the ground
# floor, at the end of the table that EAM's lute and two sheets of blank paper leave free. Two
# floors above the cellar where the secret panel 0148CA is.
$dorm = Eam-Cell 'EAMdormitory'; $dormText = Read-Text $dorm.File
$tbl = Ref-Of $dormText '01139A'; $sheetA = Ref-Of $dormText '037271'; $sheetB = Ref-Of $dormText '037272'; $panel = Ref-Of $dormText '0148CA'; $bed = Ref-Of $dormText '011374'
if ($tbl.Text -notmatch '(?m)^  Base: 0C4D58:Skyrim\.esm$') { throw 'EAM ref 01139A is no longer a NobleTableThin01' }
if ([Math]::Abs($tbl.Rot.Split(',')[2].Trim() - 1.5707964) -gt 0.001) { throw 'the table 01139A has been turned' }
# NobleTableThin01 is 156 x 36 and 63 high; turned a quarter, its long side runs along y.
# Height from the meshes, measured in a cell render (tools/cell-render inspect_refs, 2026-12-20):
# the table top is 63.3 above the table's origin, and the journal's collision reaches 0.97 BELOW
# its own origin, although its ObjectBounds say z 0..1. Set at the blank sheet's height + 0.1,
# as it was, it lay 0.6 into the table top; it now rests 0.3 above it.
$nx = $tbl.X; $ny = $tbl.Y + 66; $nz = $tbl.Z + 63.3 + 0.97 + 0.3
# The journal lies square to the table: its bounds are x -6..6, y -9..8, z 0..1 (origin underneath).
$jb = [regex]::Match($diary, '(?m)^ObjectBounds:\n  First: -6, -9, 0\n  Second: 6, 8, 1\n'); if (-not $jb.Success) { throw 'the journal model has other bounds now' }
if ([Math]::Abs($nx - $tbl.X) + 6 -gt 18 -or ($ny + 8) -gt ($tbl.Y + 78) -or ($ny - 9) -lt ($tbl.Y - 78)) { throw 'the journal is off the table top' }
# The lute 02FF38 lies along the table. Its world box, by the rotation order of CLAUDE.md
# (R = Rx(-rx) * Ry(-ry) * Rz(-rz)), must end short of the journal.
$lute = Ref-Of $dormText '02FF38'
$lb = [regex]::Match((Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'MiscItems' '0DABAB')), '(?m)^ObjectBounds:\n  First: (-?\d+), (-?\d+), (-?\d+)\n  Second: (-?\d+), (-?\d+), (-?\d+)\n')
if ($lute.Text -notmatch '(?m)^  Base: 0DABAB:Skyrim\.esm$' -or -not $lb.Success) { throw 'EAM ref 02FF38 is no longer the lute' }
$la = @($lute.Rot.Split(',') | ForEach-Object { -[double]::Parse($_.Trim(), $inv) })
$cx = [Math]::Cos($la[0]); $sx = [Math]::Sin($la[0]); $cy = [Math]::Cos($la[1]); $sy = [Math]::Sin($la[1]); $cz = [Math]::Cos($la[2]); $sz = [Math]::Sin($la[2])
# second row of Rx*Ry*Rz: world y from local (x, y, z)
$rowY = @(($sx * $sy * $cz + $cx * $sz), (-$sx * $sy * $sz + $cx * $cz), (-$sx * $cy))
$luteMaxY = $lute.Y; foreach ($i in 1, 4) { foreach ($j in 2, 5) { foreach ($k in 3, 6) { $wy = $lute.Y + $rowY[0] * [double]$lb.Groups[$i].Value + $rowY[1] * [double]$lb.Groups[$j].Value + $rowY[2] * [double]$lb.Groups[$k].Value; if ($wy -gt $luteMaxY) { $luteMaxY = $wy } } } }
if (($ny - 9) - $luteMaxY -lt 3) { throw "the journal would lie $(F (($ny - 9) - $luteMaxY)) from the lute's end at y $(F $luteMaxY)" }
if ([Math]::Abs($sheetA.Z - ($tbl.Z + 63)) -gt 2 -or [Math]::Abs($sheetB.Z - $sheetA.Z) -gt 0.5) { throw 'the blank sheets no longer lie on the table top' }
foreach ($sh in $sheetA, $sheetB) { $dist = [Math]::Sqrt([Math]::Pow($sh.X - $nx, 2) + [Math]::Pow($sh.Y - $ny, 2)); if ($dist -lt 20) { throw "the note would lie $(F $dist) from a blank sheet" } }
if ([Math]::Abs($panel.Z - $nz) -lt 200) { throw 'the note is on the floor of the secret panel' }
if ([Math]::Sqrt([Math]::Pow($bed.X - $nx, 2) + [Math]::Pow($bed.Y - $ny, 2)) -gt 400 -or [Math]::Abs($bed.Z - $tbl.Z) -gt 10) { throw 'no bed by the table any more' }
# -- the Abbot's Room Key in Adila's room, beside her Year 1 diary (offset copied from the Library)
$year1 = Ref-Of $dormText '01D7D1'
if ($year1.Text -notmatch "(?m)^  Base: 01BDED:$esc$") { throw "01D7D1 is no longer Adila's Year 1 diary" }
# The key lies ON the diary. Year 1 stands on a shelf board of the CommonShelf03 01D7C0 with its
# top at 312.2 (diary origin + 1.0, measured from journalthirst02.nif in the cell render,
# tools/cell-render). EAM's own rotation for the key lays it flat, 0.9 thick with its origin
# 0.47 above its underside, so its origin goes 0.5 above the diary's top. An earlier build put the
# key 22 units to the diary's +x side; the board ends 2 units past the diary there, and the key
# lay inside the shelf's end panel (seen in the render 2026-12-20). ObjectBounds include that
# panel, so they cannot say whether a spot is on the board.
$shelf = Ref-Of $dormText '01D7C0'
if ($shelf.Text -notmatch '(?m)^  Base: 0CE784:Skyrim\.esm$' -or $shelf.Rot -notmatch '^0, -0, 3\.14159') { throw 'the shelf under Year 1 (01D7C0, CommonShelf03, turned half round) changed' }
if ([Math]::Abs($year1.Z - 311.22) -gt 0.05 -or [Math]::Abs($year1.X - 1642.20) -gt 0.05 -or [Math]::Abs($year1.Y - 304.96) -gt 0.05) { throw "Year 1 moved to ($(F $year1.X), $(F $year1.Y), $(F $year1.Z)); re-measure its top before placing the key on it" }
$kx = $year1.X; $ky = $year1.Y; $kz = $year1.Z + 1.0 + 0.47 + 0.5
# THE MARKER ON ADILA'S YEAR 3 DIARY (objective 28, alias 6), behind the cabinet panel 0148CA in the
# cellar: EAM's temporary ref 02B320, so an XMarker of ours on the spot until the player is in the
# dormitory. The dormitory has one navmesh, and the diary's spot, the panel and the ground floor are
# all on one connected piece of it (checked 2026-12-20).
$year3 = Ref-Of $dormText '02B320'
if ($year3.Text -notmatch "(?m)^  Base: 02B31F:$esc$") { throw "02B320 is no longer Adila's Year 3 diary" }
if ([Math]::Sqrt([Math]::Pow($year3.X - $panel.X, 2) + [Math]::Pow($year3.Y - $panel.Y, 2)) -gt 300) { throw 'Year 3 is no longer by the cabinet panel' }
# Nothing else of EAM's may lie on that spot.
foreach ($pm in [regex]::Matches($dormText, '(?m)^  FormKey: ([0-9A-F]{6}):[^\n]*\n(?:  [^\n]*\n|    [^\n]*\n)*?  Placement:\n    Position: ([^,]+), ([^,]+), ([^\n]+)\n')) {
  if ($pm.Groups[1].Value -eq '01D7D1') { continue }
  $px = [double]::Parse($pm.Groups[2].Value, $inv); $py = [double]::Parse($pm.Groups[3].Value, $inv); $pz = [double]::Parse($pm.Groups[4].Value, $inv)
  if ([Math]::Abs($pz - $kz) -lt 15 -and [Math]::Sqrt([Math]::Pow($px - $kx, 2) + [Math]::Pow($py - $ky, 2)) -lt 10) { throw "the Abbot's Room Key would lie on EAM's ref $($pm.Groups[1].Value)" }
}
Write-Text $dorm.Out ((Cell-Header $dorm.File) + @"
Persistent:
- MutagenObjectType: PlacedObject
  FormKey: $(Fk $ID.NoteRef)
  MajorRecordFlagsRaw: 1024
  EditorID: _TSC_MarenNoteREF
  SkyrimMajorRecordFlags:
  - 0x400
  Base: $(Fk $ID.Note)
  Placement:
    Position: $(F $nx), $(F $ny), $(F $nz)
  MajorFlags:
  - Persistent
- MutagenObjectType: PlacedObject
  FormKey: $(Fk $ID.RoomKeyRef)
  MajorRecordFlagsRaw: 3072
  EditorID: _TSC_AbbotRoomKeyREF
  SkyrimMajorRecordFlags:
  - 0x400
  - InitiallyDisabled
  Base: 02B32A:$EAM
  Placement:
    Position: $(F $kx), $(F $ky), $(F $kz)
    Rotation: $($libKeyAt.Rot)
  MajorFlags:
  - Persistent
  - InitiallyDisabled
- MutagenObjectType: PlacedObject
  FormKey: $(Fk $ID.Year3Marker)
  MajorRecordFlagsRaw: 1024
  EditorID: _TSC_AdilaYear3Marker
  SkyrimMajorRecordFlags:
  - 0x400
  Base: 00003B:Skyrim.esm
  Placement:
    Position: $($year3.Pos)
  MajorFlags:
  - Persistent

"@ -replace "`r`n", "`n")

# ---------------------------------------------------------------- the ritual spell she casts
# As Adrian's (07): SureAI's scriptless scene effect _00E_MQ11a_DalGalarRitual, which carries the
# keyword RitualSpellEffect (the two-handed charge and release), here with the hand art, casting
# light and equip ability of the fire ritual FireDamageFFSelfArea100 07A82A.
$look = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'MagicEffects' '07A82A')
$mgef = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'MagicEffects' '0EAD88')
if ($mgef -notmatch '(?m)^- 0806E1:Skyrim\.esm$' -or $mgef -match '(?m)^VirtualMachineAdapter:' -or $mgef -notmatch '(?m)^Projectile: 06F793:Skyrim\.esm$') { throw '_00E_MQ11a_DalGalarRitual is no longer a scriptless ritual effect with the empty projectile' }
if ($look -notmatch '(?m)^- 0806E1:Skyrim\.esm$' -or $look -notmatch '(?m)^EditorID: FireDamageFFSelfArea100$') { throw '07A82A is no longer the fire ritual' }
$mgef = Sub $mgef '^FormKey: 0EAD88:Skyrim\.esm$' "FormKey: $(Fk $ID.SpellEffect)"
$mgef = Sub $mgef '^EditorID: _00E_MQ11a_DalGalarRitual$' 'EditorID: _TSC_WrittenFireME'
$mgef = [regex]::Replace($mgef, '(?m)^Version2: \d+\n', '')
$mgef = Sub $mgef '(?s)^Name:\n(?:  [^\n]*\n)*' "Name:`n$(English 'Written Fire' '  ')"
foreach ($key in 'CastingArt', 'CastingLight', 'EquipAbility') {
  $lm = [regex]::Match($look, "(?m)^${key}: ([0-9A-F]{6}:Skyrim\.esm)$"); if (-not $lm.Success) { throw "FireDamageFFSelfArea100 has no $key" }
  $mgef = Sub $mgef "^${key}: [0-9A-F]{6}:Skyrim\.esm$" "${key}: $($lm.Groups[1].Value)"
}
Write-Text (Join-Path $tree ('MagicEffects\_TSC_WrittenFireME - {0:X6}_{1}.yaml' -f $ID.SpellEffect, $ESP)) $mgef
$spell = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Spells' '0EAECD')
$spell = Sub $spell '^FormKey: 0EAECD:Skyrim\.esm$' "FormKey: $(Fk $ID.Spell)"
$spell = Sub $spell '^EditorID: _00E_MQ11a_DalGalarRitualSpell$' 'EditorID: _TSC_WrittenFire'
$spell = [regex]::Replace($spell, '(?m)^Version2: \d+\n', '')
$spell = Sub $spell '^ChargeTime: 6$' 'ChargeTime: 3'
$spell = Sub $spell '^- BaseEffect: 0EAD88:Skyrim\.esm$' "- BaseEffect: $(Fk $ID.SpellEffect)"
Write-Text (Join-Path $tree ('Spells\_TSC_WrittenFire - {0:X6}_{1}.yaml' -f $ID.Spell, $ESP)) $spell

Write-Seq
"quest $tsc; objective 10 points at EAM's map marker $fkMonastery, 20 at her journal; 22 to 30 follow alias 6"
"Maren's journal $(Fk $ID.NoteRef) at ($(F $nx), $(F $ny), $(F $nz)) on table 01139A, $(F (($ny - 9) - $luteMaxY)) clear of the lute; $words words"
"objective 22 points at alias 6: the Abbot's Room Key $(Fk $ID.RoomKeyRef) at ($(F $kx), $(F $ky), $(F $kz)) beside Adila's Year 1 diary"
"objective 23 points at alias 6: marker $(Fk $ID.ChapelKeyMarker) on the Chapel Key 042F4A at ($($keyAt.Groups[1].Value)), then the key itself in the Abbot's Room"
"objective 27 points at alias 6: marker $(Fk $ID.MarenMarker) on Maren's body at ($($corpse.Pos)), then her body in the Dock Storage"
"objectives 24 and 25 point at alias 6: marker $(Fk $ID.AbbotMarker) at the Abbot's place ($($abbotAt.Groups[1].Value)) until the script moves it onto him"
"force greet: package $(Fk $ID.GreetPackage) names topic $(Fk $ID.AskTopic), spent by Global $asked"
"wall activator $(Fk $ID.WallRef) over 08C8BC at ($($wall.Pos)), scale $WALLSCALE"
"Year 3 marker $(Fk $ID.Year3Marker) at ($($year3.Pos))"
"letter $(Fk $ID.Letter) and the cabinet key 043BE5 are in Maren's inventory (0A228A); Maren marker at ($($corpse.Pos))"
"reward tomes: $(($rewards | ForEach-Object { "$($_.Prompt) $($_.Tome)" }) -join '  ')"
