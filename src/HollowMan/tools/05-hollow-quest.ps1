#requires -Version 5.1
<#
.SYNOPSIS
  The quest "The Hollow Man": its record, every line of dialogue, the stone, the toy ship in Fortress Rockwatch,
  and the SEQ. After 04. Compile the scripts first. Then 07: this one wipes its lines and its refs.
.DESCRIPTION
  One quest holds everything (one Hello topic per quest; see the enderal-dialogue skill). Stages and what moves
  them are in _THM_HollowQuest.psc, which also shows the objectives; the record has no stage fragments.
  THE SHIP. SureAI put a toy ship (03CFD0) on the table by the Experimenter's bed. Ours lies over it with the
  same model, 3% larger, as an activator, off until he is dead. A player who killed him before the quest is
  covered, and nothing hangs on his own death script or on his ashes.
  THE FATE of Corvan is a Global: 1 kept, 2 released. Stock and reward are the same either way.
#>
. (Join-Path $PSScriptRoot 'thm-common.ps1')
$sky = Join-Path $ref 'Skyrim'; $fsTree = Join-Path $ref 'EnderalFS'
$Q = Fk $ID.Quest
foreach ($g in 'DialogTopics', 'DialogBranches') { $old = Join-Path $tree $g; if (Test-Path -LiteralPath $old) { Remove-Item -LiteralPath $old -Recurse -Force } }   # all of it is written below
$isIsra = Cond 'GetIsIDConditionData' @("Object: $(Fk $ID.Isra)") '' 1
# After hours there is no talking to her: no greeting but the warning, and no topic to start from (user, 2027-01-01)
$welcome = Cond 'IsTrespassingConditionData' @('RunOnType: Target') '' 0
$intruder = Cond 'IsTrespassingConditionData' @('RunOnType: Target') '' 1
function St([string]$op, [int]$v, [bool]$or = $false) { Cond-Stage $Q $op $v $or }
function Between([int]$from, [int]$to) { (St 'GreaterThanOrEqualTo' $from) + (St 'LessThan' $to) }
$open = (St 'LessThan' 50 $true) + (St 'GreaterThanOrEqualTo' 100)      # not while she works and decides

# ---------------------------------------------------------------- dialogue
# One player line and her answer. $links are the topics the answer leads to.
function Line([string]$name, [string]$branch, [string]$prompt, [string[]]$text, [string]$conds = '', [string[]]$links = @(), $fragment = $null, [string]$flags = '') {
  # a voice file's name is proven only for topics of 15 letters or more
  $edid = "_THM_${name}Topic"; if ($edid.Length -lt 15) { $edid = "_THM_${name}PlayerTopic" }
  if ($name -eq $branch) { $conds = $welcome + $conds }      # the topics a conversation starts from; one begun before closing time runs on
  $dir = Write-PlayerTopic $ID["${name}Topic"] $edid $prompt $ID["${branch}Branch"] $ID.Quest
  Write-Info $dir $ID["${name}Info"] (Info-Text $ID["${name}Info"] $text ($isIsra + $conds) 'Null' $flags @($links | ForEach-Object { $ID["${_}Topic"] }) $fragment)
}
function Branch([string]$name) { Write-Branch $ID["${name}Branch"] "_THM_${name}Branch" $ID.Quest $ID["${name}Topic"] }

# Until she is talked round, her door and her books are the only things to ask about. Talking to her opens the
# shop (Trust 1), and having seen the shop opens the quest (Trust 2). A quest already begun counts as trust.
function Trust([string]$op, [int]$v, [bool]$or = $false) { Cond 'GetGlobalValueConditionData' @("Global: $(Fk $ID.Trust)") $op $v $or }
$trusted = (Trust 'GreaterThanOrEqualTo' 1 $true) + (St 'GreaterThanOrEqualTo' 10)
$won = @{ Script = '_THM_TIF_Trust'; When = 'OnBegin'; Props = @(@{ Name = 'Trust'; Object = (Fk $ID.Trust) }) }
Write-Text (Path-Of 'Globals' '_THM_IsraTrust' $ID.Trust) "MutagenObjectType: GlobalShort`nFormKey: $(Fk $ID.Trust)`nEditorID: _THM_IsraTrust`nData: 0`n"

Branch 'Place'
Line 'Place' 'Place' 'What is this place?' @("A cupboard with a door on it. I live here. You don't.") ((St 'LessThan' 10) + (Trust 'LessThan' 1)) @('Books')
Line 'Books' 'Place' 'There are a lot of books in here.' @("I'm a slow reader.") '' @('Subject')
Line 'Subject' 'Place' 'These are about Entropy.' @('...Shut the door. Who sent you?') '' @('Nobody', 'Report', 'Keeper')
Line 'Nobody' 'Place' 'Nobody. I want to learn.' @(
  "They all say that. The Order's men say it best."
  "But they don't usually wipe their feet. Isra Candlewick. Look, don't touch, and you were never here.") '' @() $won
Line 'Report' 'Place' 'I could report you.' @(
  "You could. Then you'd have to explain how you knew what you were looking at."
  "Isra Candlewick. Now we both know something about each other.") '' @() $won
Line 'Keeper' 'Place' 'I serve the Holy Order.' @(
  "Then you've come to arrest me or to buy something, and you haven't drawn a weapon."
  "Isra Candlewick. Keep your voice down.") (Cond-Stage $fkMQ06 'GreaterThanOrEqualTo' 52) @() $won

Branch 'Barter'
Line 'Barter' 'Barter' 'What do you have for sale?' @('Nothing you should read by a window.') ($open + $trusted) @() @{ Script = '_THM_TIF_Barter'; When = 'OnEnd'; Props = $won.Props }

# The user's wording (2026-12-27), up to the two ways to answer her; her replies to those are Claude's.
Branch 'Ask'
Line 'Ask' 'Ask' 'Do you have anything stronger?' @(
  "No. I have what I was taught before I ran."
  "The rest is in the head of the man who taught me. If he still has a head.") ((St 'LessThan' 10) + (Trust 'GreaterThanOrEqualTo' 2)) @('Man')
Line 'Man' 'Ask' 'Who was he?' @("Corvan. The best entropist I ever met, and I'd have followed him off a cliff.") '' @('Where')
Line 'Where' 'Ask' 'Where is he now?' @("Fortress Rockwatch, up in the Frostcliff Mountains. I used to live there before I ran away.") '' @('Why')
Line 'Why' 'Ask' 'If he was the best entropist you ever met, why run away?' @(
  "Because he stopped being the man I knew. He started experimenting, and his experiments required test subjects."
  "Prisoners, beggars, whoever the wild mages dragged up there. I told myself they were dying anyway."
  "Then one night he called me, and it was his voice. But it wasn't living anymore."
  "I was in Ark within the week.") '' @('Stop', 'Learn')
$toStone = @('Stone', 'Accept', 'Later')
Line 'Stop' 'Ask' 'Someone should stop him.' @(
  "Someone should. I've been waiting for it to be someone else."
  "A blade isn't enough, though. When he falls, he'll come apart, and what's left will run for something it knows. Find it, and hold this stone up to it."
  "It's a Pyrean crystal. It will keep him where he can't hurt anybody. And he'll tell me what he knows. Something good ought to come out of that place.") '' $toStone
Line 'Learn' 'Ask' 'Do you think we could learn his secrets?' @(
  "You ask that very calmly. ...So did I, once."
  "A blade isn't enough, though. When he falls, he'll come apart, and what's left will run for something it knows. Find it, and hold this stone up to it."
  "It's a Pyrean crystal. It will keep him where he can't hurt anybody. And he'll tell me what he knows. Something good ought to come out of that place.") '' $toStone
Line 'Stone' 'Ask' 'You want to put him in a stone?' @('He put eleven people in stones. I counted.') '' @('Accept', 'Later')
Line 'Accept' 'Ask' "I'll go to Rockwatch." @(
  "Then take the stone, and don't go up there half asleep. There are wild mages, things he built, and trolls the cold brought in."
  "He's at the very top. He always did like a view.") '' @() @{ Script = '_THM_TIF_Accept'; When = 'OnEnd' }
Line 'Later' 'Ask' 'I need to think about it.' @("Do. He's not getting any older.")

Branch 'Advice'
Line 'Advice' 'Advice' 'Is there anything I should know about Corvan?' @("He'll come at you with lightning. And he won't tire. That was the point.") (Between 10 30)

Branch 'HandIn'
$asks = @('Ship', 'Circle', 'Ready')
Line 'HandIn' 'HandIn' "It's done." @("Give it here. ...It's warm. He was never warm.") (St 'EqualTo' 40) $asks
Line 'Ship' 'HandIn' 'What was left of him went to a toy ship by his bed.' @(
  "He kept it? ...It was his boy's. The fever took him, the winter before I came."
  "Corvan never spoke of it. I dusted round it for three years.") '' $asks
# What she says to a player who has seen it (07). Whether she meant to leave the circle open is never settled (user, 2026-12-27).
Line 'Circle' 'HandIn' 'You told him the third circle was closed.' @('I thought it was.') (Cond-Global (Fk $ID.SeenCircle) 1) (@('DidYou') + $asks)
Line 'DidYou' 'HandIn' 'Did you?' @("I've had six years to make up my mind. I still change it.") '' $asks
Line 'Ready' 'HandIn' 'What happens now?' @("Now I wake him. Stay, if you like. I'd rather not be alone with him.") '' @() @{ Script = '_THM_TIF_HandIn'; When = 'OnEnd' }

Branch 'Choice'
$rewards = @('Sword', 'Elemental', 'Death')
$firstCopy = "You've earned the first copy. Which will it be?"
Line 'Choice' 'Choice' 'What did he say?' @(
  "Every word I asked for. And then he asked me if I'd leave a lamp on."
  "What should I do with him?") (St 'EqualTo' 60) @('Promise', 'Keep', 'Break', 'Yours')
Line 'Promise' 'Choice' 'He promised his boy a lamp, too.' @("...Don't tell me that and then ask me to decide.") (Cond-Global (Fk $ID.SeenLamp) 1) @('Keep', 'Break', 'Yours')
Line 'Keep' 'Choice' 'Keep him. He may know more.' @("He does. And he'll talk, given time. Everyone does, in the dark.", $firstCopy) '' $rewards @{ Script = '_THM_TIF_Keep'; When = 'OnBegin' }
Line 'Break' 'Choice' 'Break the stone. Let him go.' @("He didn't do that for any of the others.", "...No. That's rather the reason to, isn't it?", $firstCopy) '' $rewards @{ Script = '_THM_TIF_Break'; When = 'OnBegin' }
Line 'Yours' 'Choice' "He was your teacher. You decide." @("Coward.", "...Fine. So was I. Let him go, then.", $firstCopy) '' $rewards @{ Script = '_THM_TIF_Break'; When = 'OnBegin' }

Branch 'Reward'
Line 'Reward' 'Reward' 'About that first copy.' @('Yes. Which will it be?') (St 'EqualTo' 70) $rewards
$thanks = @("Good choice. Don't cast it twice in a row. It takes what it takes.")
foreach ($rw in @(@('Sword', 'Summon Mystical Sword (Rank V).', '137981'), @('Elemental', 'Summon Soil Elemental (Rank II).', '13793E'), @('Death', 'Deathstorm.', '1379E6'))) {
  if ((Read-Text (Join-Path $tree "LeveledItems\_THM_Isra_MasterTomes - 000B05_$ESP.yaml")) -notmatch "Reference: $($rw[2]):Skyrim") { throw "$($rw[2]) is not one of the Master tomes" }
  Line $rw[0] 'Reward' $rw[1] $thanks '' @() @{ Script = '_THM_TIF_Reward'; When = 'OnEnd'; Props = @(@{ Name = 'Tome'; Object = "$($rw[2]):Skyrim.esm" }) }
}

# Her greetings: one Hello topic, conditions that exclude each other where the line is not Random.
$hello = Write-BarkTopic $ID.Hello '_THM_IsraHello' $ID.Quest 'Misc' 'Hello' 'HELO'
$prev = 'Null'
foreach ($h in @(
  @('HelloFirst', 'The sign says closed. Most people take the hint.', 'SayOnce', (St 'LessThan' 10)),
  @('HelloBefore', "Back again. You didn't tell anyone, did you?", '', (St 'LessThan' 10)),
  @('HelloAway', "Is he dead? No, don't tell me. You'd look worse.", '', (Between 10 40)),
  @('HelloFilled', "You're back. And there's something in your bag that wants out.", '', (St 'EqualTo' 40)),
  @('HelloChoice', "That's all of it. Every spell he had, and he never stumbled over a word.", '', (St 'EqualTo' 60)),
  @('HelloReward', "I still owe you a book.", '', (St 'EqualTo' 70)),
  @('HelloKept', "He's quiet today. I don't like it when he's quiet.", 'Random', ((St 'GreaterThanOrEqualTo' 100) + (Cond-Global (Fk $ID.Fate) 1))),
  @('HelloBroken', "I keep listening for him. Silly.", 'Random', ((St 'GreaterThanOrEqualTo' 100) + (Cond-Global (Fk $ID.Fate) 1))),
  @('HelloSign', "The sign's down. I've had two customers. One of them was lost.", 'Random', (St 'GreaterThanOrEqualTo' 100)),
  @('HelloReleased', "Mind the floor by the table. I'm still finding splinters of him.", 'Random', ((St 'GreaterThanOrEqualTo' 100) + (Cond-Global (Fk $ID.Fate) 2))))) {
  Write-Info $hello $ID[$h[0]] (Info-Text $ID[$h[0]] @($h[1]) ($isIsra + $welcome + $h[3]) $prev $h[2]); $prev = Fk $ID[$h[0]]
}
# Spoken to by a trespasser: the first warning, borrowed with its recording, and Goodbye. Last in the chain: an info must follow the one it names. In the shape of SureAI's 139D04.
foreach ($c in @(@('HelloClosedA', 'TrespassA1', (St 'LessThan' 100)), @('HelloClosedB', 'TrespassB1', (St 'GreaterThanOrEqualTo' 100)))) {
  Write-Info $hello $ID[$c[0]] ("FormKey: $(Fk $ID[$c[0]])`nFlags:`n  Flags:`n  - Goodbye`nPreviousDialog: $prev`nFavorLevel: None`nResponseData: $(Fk $ID[$c[1]])`nConditions:`n" + $isIsra + (Cond 'IsInDialogueWithPlayerConditionData' @() '' 1) + $intruder + $c[2])
  $prev = Fk $ID[$c[0]]
}

# From 20 to 8 the shop is closed (_THM_ShopHours). A line for each of the engine's three warnings, in the shape of SureAI's
# merchants (ForgottenStoriesMiscDialogue_Trespass 02EE83). No guards: she is the last person to call them.
$tres = Write-BarkTopic $ID.Trespass '_THM_IsraTrespass' $ID.Quest 'Combat' 'Trespass' 'TRES'
foreach ($w in @(
  @('TrespassA1', "We're closed. This time I mean it.", 1, (St 'LessThan' 100)),
  @('TrespassA2', "I can't call the guards, and we both know why. I'd have to think of something else.", 2, (St 'LessThan' 100)),
  @('TrespassA3', 'Something else it is, then.', 3, (St 'LessThan' 100)),
  @('TrespassB1', 'I open at eight. In the morning. Even for you.', 1, (St 'GreaterThanOrEqualTo' 100)),
  @('TrespassB2', "I like you. I'd like you more on the other side of that door.", 2, (St 'GreaterThanOrEqualTo' 100)),
  @('TrespassB3', 'I did ask. Twice.', 3, (St 'GreaterThanOrEqualTo' 100)))) {
  $when = $intruder + (Cond 'GetTrespassWarningLevelConditionData' @() '' $w[2])
  Write-Info $tres $ID[$w[0]] (Info-Text $ID[$w[0]] @($w[1]) ($isIsra + $when + $w[3]))
}

# The dictation: spoken with Say(), so its branch is neither top-level nor blocking.
$scene = @(@('Isra', "Corvan. It's me."), @('Corvan', 'Isra. You left the third circle open. I had to close it myself.'), @('Isra', "Six years, and that's the first thing you say."),
  @('Corvan', 'It is dark in here. Is this what they had?'), @('Isra', 'Yes. The spells, Corvan. All of them. From the beginning.'), @('Corvan', 'Then write. I will only say it once.'))
for ($i = 1; $i -le 6; $i++) {
  $dir = Write-PlayerTopic $ID["Line$i"] "_THM_DictationLine$i" '' $ID.SceneBranch $ID.Quest
  Write-Info $dir $ID["LineInfo$i"] (Info-Text $ID["LineInfo$i"] @($scene[$i-1][1]) (Cond 'GetIsIDConditionData' @("Object: $(Fk $ID[$scene[$i-1][0]])") '' 1))
}
Write-Text (Path-Of 'DialogBranches' '_THM_DictationBranch' $ID.SceneBranch) "FormKey: $(Fk $ID.SceneBranch)`nEditorID: _THM_DictationBranch`nQuest: $Q`nCategory: Player`nFlags: []`nStartingTopic: $(Fk $ID.Line1)`n"

# ---------------------------------------------------------------- items, ship
$gem = Read-Text (Find-Record $sky 'SoulGems' '02E504'); $gemModel = [regex]::Match($gem, '(?m)^Model:\n(?:  [^\n]*\n)+').Value
foreach ($o in @(@('StoneEmpty', '_THM_HollowStone', 'Hollow Stone'), @('StoneFilled', '_THM_HollowStoneFilled', 'Hollow Stone (Corvan)'))) {
  Write-Text (Path-Of 'MiscItems' $o[1] $ID[$o[0]]) "FormKey: $(Fk $ID[$o[0]])`nEditorID: $($o[1])`nObjectBounds:`n  First: -3, -3, -11`n  Second: 3, 3, 11`nName:`n$(English $o[2] '  ')${gemModel}Value: 0`nWeight: 1`n"
}
$cellRel = 'Cells\7\5\Felsenwacht - 0375C5_Skyrim.esm\RecordData.yaml'
$base = Read-Text (Join-Path $sky $cellRel); $fsCell = Read-Text (Join-Path $fsTree $cellRel)
$ship = Get-Ref $base '03CFD0:Skyrim.esm'
$pl = [regex]::Match($ship, '  Base: 0DAA86:Skyrim\.esm\n  Placement:\n    Position: ([^\n]+)\n    Rotation: ([^\n]+)\n'); if (-not $pl.Success -or $fsCell -match 'FormKey: 03CFD0:') { throw "SureAI's toy ship moved" }
$st = Read-Text (Find-Record $sky 'Statics' '0DAA86')
$look = [regex]::Match($st, '(?m)^ObjectBounds:\n  [^\n]+\n  [^\n]+\n').Value; $shipModel = [regex]::Match($st, '(?m)^Model:\n(?:  [^\n]*\n)+').Value
Write-Text (Path-Of 'Activators' '_THM_ToyShipAct' $ID.ShipAct) "FormKey: $(Fk $ID.ShipAct)`nEditorID: _THM_ToyShipAct`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _THM_ToyShip`n    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: HollowQuest`n      Object: $Q`n${look}Name:`n$(English 'Toy Ship' '  ')${shipModel}MarkerColor: '#00CC4C33'`nActivateTextOverride:`n$(English 'Hold up the stone' '  ')Flags: []`n"
$xyz = $pl.Groups[1].Value -split ', '
$near = "$($xyz[0]), $($xyz[1]), {0}"; $sz = D $xyz[2]
$refs = (Placed $ID.ShipRef '_THM_ToyShipREF' (Fk $ID.ShipAct) $pl.Groups[1].Value $pl.Groups[2].Value $true).Replace("  Placement:`n", "  Scale: 1.03`n  Placement:`n")
$refs += (Placed $ID.ShipGlow '_THM_ToyShipGlowREF' '11E2E4:Skyrim.esm' ($near -f (F ($sz + 30))) '' $true $false $ID.ShipRef).Replace("  EnableParent:", "  Radius: -1340`n  EnableParent:")
$refs += (Placed $ID.ShipMist '_THM_ToyShipMistREF' '077775:Skyrim.esm' ($near -f (F ($sz + 4))) '' $true $false $ID.ShipRef).Replace("  EnableParent:", "  Scale: 0.35`n  EnableParent:").Replace("  Scale: 0.35`n  EnableParent:`n    Reference: $(Fk $ID.ShipRef)`n", "  EnableParent:`n    Reference: $(Fk $ID.ShipRef)`n  Scale: 0.35`n")
$refs += Placed $ID.BossMarker '_THM_ExperimenterMarker' '00003B:Skyrim.esm' '-3709.7646, -343.60468, 1075' ''
$out = (Cell-Header $fsCell) + "Persistent:`n" + $refs
if ($out -match 'NavigationMeshes:') { throw 'the navmesh came along' }
Write-Text (Join-Path $tree $cellRel) $out

# ---------------------------------------------------------------- quest
foreach ($g in 'SeenEleventh', 'SeenCircle', 'SeenLamp', 'SeenThrone') { Write-Text (Path-Of 'Globals' "_THM_$g" $ID[$g]) "MutagenObjectType: GlobalShort`nFormKey: $(Fk $ID[$g])`nEditorID: _THM_$g`nData: 0`n" }
Write-Text (Path-Of 'Globals' '_THM_CorvanFate' $ID.Fate) "MutagenObjectType: GlobalShort`nFormKey: $(Fk $ID.Fate)`nEditorID: _THM_CorvanFate`nData: 0`n"
$props = @{ IsraRef = Fk $ID.IsraRef; CorvanBase = Fk $ID.Corvan; Fortress = '0375C5:Skyrim.esm'; BossMarker = Fk $ID.BossMarker; ShipRef = Fk $ID.ShipRef; StoneEmpty = Fk $ID.StoneEmpty; StoneFilled = Fk $ID.StoneFilled
  StoneOnDesk = Fk $ID.StoneRef; StandMarker = Fk $ID.Stand; SignParent = Fk $ID.SignParent; MasterChanceNone = Fk $ID.MasterGlobal; Fate = Fk $ID.Fate; MerchantChest = Fk $ID.ChestRef; MasterTomes = Fk $ID.MasterStock
  Target = $Q; Capture = '056AC6:Skyrim.esm'; Scream = '0EAEC6:Skyrim.esm' }
for ($i = 1; $i -le 6; $i++) { $props["Line$i"] = Fk $ID["Line$i"] }
$script = Read-Text (Join-Path $repo 'src\HollowMan\Scripts\source\_THM_HollowQuest.psc')
foreach ($n in 'StoneRef', 'Stand', 'VisQuest', 'ShopHours') { if (-not $script.Contains(('GetFormFromFile(0x{0:X3}, "{1}")' -f $ID[$n], $ESP))) { throw "the script does not know $n" } }
$want = @([regex]::Matches($script, '(?m)^\w+ Property (\w+) Auto$') | ForEach-Object { $_.Groups[1].Value } | Sort-Object); $have = @($props.Keys | Sort-Object)
if (($want -join ' ') -ne ($have -join ' ')) { throw "script properties '$($want -join ' ')' but the quest fills '$($have -join ' ')'" }
$stages = @(
  @(10, "A bookseller in the Undercity wants me to kill the man who taught her, and to bring back what is left of him in a stone. His name was Corvan, and he is at the top of Fortress Rockwatch in the Frostcliff Mountains. She says he has the master spells of Entropy in his head. She did not say what she will do with him afterwards.", 'Travel to Fortress Rockwatch (****)', 0),
  @(20, "I am in Fortress Rockwatch. Corvan, or whatever he has become, should be in the highest room.", 'Defeat the Experimenter (****)', 0),
  @(30, "The thing that was Corvan came apart, and what was left of him fled. Isra said it would run for something it knows. I should look around the room he lived in.", 'Catch what is left of Corvan', 0),
  @(40, "What was left of Corvan had gone to a toy ship beside his bed. It is in the stone now. I should bring it to Isra Candlewick in the Undercity.", 'Bring the stone to Isra Candlewick', 1),
  @(50, "Isra is waking what is in the stone.", 'Listen', 1),
  @(60, "Corvan has dictated his master spells to Isra. Now she asks me what should become of him.", "Decide Corvan's fate", 1),
  @(70, '', '', 1),
  @(100, "Isra has the master spells of Entropy, and she sells them to whoever finds her door. She gave me the first copy.", '', 1))
$quest = "FormKey: $Q`nEditorID: _THM_HollowMan`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _THM_HollowQuest`n    Properties:`n"
foreach ($k in $have) { $quest += "    - MutagenObjectType: ScriptObjectProperty`n      Name: $k`n"; if ($k -eq 'Target') { $quest += "      Object: $Q`n      Alias: 0`n" } else { $quest += "      Object: $($props[$k])`n" } }
$quest += "Name:`n$(English 'The Hollow Man' '  ')Flags:`n- StartGameEnabled`n- 0x10`nPriority: 50`nFilter: Side Quests\Ark\`nStages:`n"
foreach ($s in $stages) { $quest += "- Index: $($s[0])`n"; if ($s[1]) { $fl = 'Flags: []'; if ($s[0] -eq 100) { $fl = "Flags:`n    - CompleteQuest" }; $quest += "  LogEntries:`n  - $fl`n    Entry:`n$(English $s[1] '      ')" } }
$quest += "Objectives:`n"
foreach ($s in $stages) { if ($s[2]) { $al = '  - {}'; if ($s[3]) { $al = "  - AliasID: $($s[3])" }; $quest += "- Index: $($s[0])`n  Flags: []`n  DisplayText:`n$(English $s[2] '    ')  Targets:`n$al`n" } }
$quest += "NextAliasID: 2`nAliases:`n- Name: Target`n  Flags:`n  - Optional`n  - AllowDisabled`n  ForcedReference: 14F854:Skyrim.esm`n  VoiceTypes: Null`n- ID: 1`n  Name: Isra`n  Flags:`n  - AllowDisabled`n  ForcedReference: $(Fk $ID.IsraRef)`n  VoiceTypes: Null`n"
Write-Text (Path-Of 'Quests' '_THM_HollowMan' $ID.Quest) $quest
if ((Read-Text (Find-Record $sky 'SoundMarkers' '0EAEC6')) -notmatch 'DevourSoulScream') { throw '0EAEC6 is not the scream' }
Write-Seq
