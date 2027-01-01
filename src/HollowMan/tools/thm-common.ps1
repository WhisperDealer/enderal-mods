#requires -Version 5.1
<#
.SYNOPSIS
  Shared by The Hollow Man's generators: paths, FormIDs and helpers. Dot-source it; it writes nothing.
.DESCRIPTION
  Master Tomes - The Hollow Man.esp is an ESL with 800-FFF to itself (prefix _THM_):
    800-AFF  the shop cell and its refs          (01, 03, 06)
    B00-B3F  Isra, Corvan, vendor records        (04)
    B40-BFF  quest and dialogue                  (05)
    C00-CFF  the visions in Rockwatch            (07)
    D00-D7F  items, effects, refs placed in SureAI's cells (02, 05, 07)
  NB: PowerShell names are case-insensitive: record text and FormKeys must not share a name.
#>
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$ref  = Join-Path $repo 'reference\base'
$tree = Join-Path $repo 'src\HollowMan\HollowManESP'
$enc  = New-Object System.Text.UTF8Encoding($false)
$inv  = [Globalization.CultureInfo]::InvariantCulture
$ESP  = 'Master Tomes - The Hollow Man.esp'

$ID = [ordered]@{
  ShopCell   = 0x800   # CELL _THM_IsraShop
  ShopDoor   = 0x801   # REFR the shop's exit, paired with the stall's door 0CC545
  # 802-9FF: the room's refs, in source order (01); A00-A3F: what 03 adds
  Enchanter = 0xA00; Poster2 = 0xA02
  # A10-A12 burned: the stone, its light and her marker at the desk by the bed. A save that has seen a ref keeps its
  # old position, so a ref that moves gets a new ID; _THM_HollowQuest.psc knows StoneRef and Stand by number
  StoneRef  = 0xA14    # REFR the stone on her long table, off until the hand-in
  StoneGlow = 0xA15    # REFR its light, enable parent StoneRef
  Stand     = 0xA16    # REFR where she stands behind the long table, before the stone (stages 50-99)
  Counter   = 0xA13    # REFR behind the long table: where she keeps shop
  BedMarker = 0xA17    # REFR on the floor beside her bed: the sleep package looks for a bed near it
  ShopHours = 0xA18    # REFR XMarker with _THM_ShopHours: the shop is not public from 20 to 8; _THM_HollowQuest.psc knows it by number
  Chair     = 0x84E    # REFR the chair at her long table, numbered by 01; 04 makes it persistent, since a package names it
  Navmesh   = 0xAFF
  # --- B00-B3F (04)
  Isra = 0xB00; VendorFaction = 0xB01; Chest = 0xB02; Hook = 0xB03; Stock = 0xB04; MasterStock = 0xB05; MasterGlobal = 0xB06
  IsraRef = 0xB07; ChestRef = 0xB08; WalkPackage = 0xB0A; CounterPackage = 0xB0B; SleepPackage = 0xB0C; SitPackage = 0xB0D
  # B09 burned: PACK _THM_IsraSandbox, the whole room; she kept stopping on long walks (2026-12-27)
  Corvan = 0xB10       # NPC_ never placed: the scene makes him, unseen, to have a voice and a subtitle
  # --- B40-CFF: the quest (05). Append only; a topic is followed by its info
  Quest = 0xB40; Fate = 0xB41   # GLOB _THM_CorvanFate: 1 kept, 2 released
  Hello = 0xB42; HelloFirst = 0xB43; HelloBefore = 0xB44; HelloAway = 0xB45; HelloFilled = 0xB46; HelloChoice = 0xB47; HelloReward = 0xB48; HelloKept = 0xB49; HelloBroken = 0xB4A; HelloSign = 0xB4B; HelloReleased = 0xB4C
  # B50-B56 burned: "Who are you?" and its two replies, first build (2026-12-27)
  BarterBranch = 0xB58; BarterTopic = 0xB59; BarterInfo = 0xB5A
  AskBranch = 0xB60; AskTopic = 0xB61; AskInfo = 0xB62; ManTopic = 0xB63; ManInfo = 0xB64;   # B65-B68 burned: "What did he do?", "What do you need from me?"
  StoneTopic = 0xB69; StoneInfo = 0xB6A; AcceptTopic = 0xB6B; AcceptInfo = 0xB6C; LaterTopic = 0xB6D; LaterInfo = 0xB6E
  AdviceBranch = 0xB70; AdviceTopic = 0xB71; AdviceInfo = 0xB72
  HandInBranch = 0xB78; HandInTopic = 0xB79; HandInInfo = 0xB7A; ShipTopic = 0xB7B; ShipInfo = 0xB7C; ReadyTopic = 0xB7D; ReadyInfo = 0xB7E
  ChoiceBranch = 0xB80; ChoiceTopic = 0xB81; ChoiceInfo = 0xB82; KeepTopic = 0xB83; KeepInfo = 0xB84; BreakTopic = 0xB85; BreakInfo = 0xB86; YoursTopic = 0xB87; YoursInfo = 0xB88
  RewardBranch = 0xB90; RewardTopic = 0xB91; RewardInfo = 0xB92; SwordTopic = 0xB93; SwordInfo = 0xB94; ElementalTopic = 0xB95; ElementalInfo = 0xB96; DeathTopic = 0xB97; DeathInfo = 0xB98
  SceneBranch = 0xBA0
  Line1 = 0xBA1; LineInfo1 = 0xBA2; Line2 = 0xBA3; LineInfo2 = 0xBA4; Line3 = 0xBA5; LineInfo3 = 0xBA6
  Line4 = 0xBA7; LineInfo4 = 0xBA8; Line5 = 0xBA9; LineInfo5 = 0xBAA; Line6 = 0xBAB; LineInfo6 = 0xBAC
  Trust = 0xBB0        # GLOB _THM_IsraTrust: 1 once she has been talked round, 2 once her shop has been opened
  PlaceBranch = 0xBB1; PlaceTopic = 0xBB2; PlaceInfo = 0xBB3; BooksTopic = 0xBB4; BooksInfo = 0xBB5; SubjectTopic = 0xBB6; SubjectInfo = 0xBB7
  NobodyTopic = 0xBB8; NobodyInfo = 0xBB9; ReportTopic = 0xBBA; ReportInfo = 0xBBB; KeeperTopic = 0xBBC; KeeperInfo = 0xBBD
  WhereTopic = 0xBC0; WhereInfo = 0xBC1; WhyTopic = 0xBC2; WhyInfo = 0xBC3; StopTopic = 0xBC4; StopInfo = 0xBC5; LearnTopic = 0xBC6; LearnInfo = 0xBC7
  # Isra's answers to what the visions showed (05), each behind a Global that its vision sets (07)
  CircleTopic = 0xBC8; CircleInfo = 0xBC9; DidYouTopic = 0xBCA; DidYouInfo = 0xBCB; PromiseTopic = 0xBCE; PromiseInfo = 0xBCF
  # BCC, BCD burned: what she said about the prisoner's lamp (removed at the user's request, 2026-12-27)
  SeenEleventh = 0xBD0; SeenCircle = 0xBD1; SeenLamp = 0xBD2; SeenThrone = 0xBD3   # GLOB
  # What she says to a trespasser (05): the first, second and last warning, before and after her quest
  Trespass = 0xBD4; TrespassA1 = 0xBD5; TrespassA2 = 0xBD6; TrespassA3 = 0xBD7; TrespassB1 = 0xBD8; TrespassB2 = 0xBD9; TrespassB3 = 0xBDA
  HelloClosedA = 0xBDB; HelloClosedB = 0xBDC   # spoken to after hours: the first warning again, and no conversation
  # --- C00-C7F: the visions in Rockwatch (07). The lines' IDs are added below the table: C20 on, a topic followed by its info
  VisQuest = 0xC00; VisBranch = 0xC01; VisPlace = 0xC02; VisCorvan = 0xC03; VisIsra = 0xC04; VisPrisoner = 0xC05; VisBoy = 0xC06
  VisCageAct = 0xC07; VisBedAct = 0xC08; VisShade = 0xC09; VisMage = 0xC0A; VisThroneAct = 0xC0B; VisPkShadeCage = 0xC0C; VisPkManCage = 0xC0D
  VisPkCorvanBed = 0xC11; VisPkCorvanSit = 0xC12; VisPkIsraBed = 0xC14; VisPkIsraOut = 0xC16
  VisPkShadeBed = 0xC17; VisPkShadeThrone = 0xC18; VisPkShadeShip = 0xC19; VisPkMage = 0xC1A; VisPkMageOut = 0xC1F
  VisStepLeftSD = 0xC1B; VisStepRightSD = 0xC1C; VisStepLeft = 0xC1D; VisStepRight = 0xC1E
  # burned with The Eleventh, which The Name replaced (2026-12-27): C10, C13, C20-C2F, D27, D29, D2E, D31, D32
  # C15, D2B, C44 and C45 burned: her walk to the workbench and an eleventh line, first build (2026-12-27)
  # --- D00-D7F: items, and what is placed in SureAI's cells
  StoneEmpty = 0xD00; StoneFilled = 0xD01; StoneStatic = 0xD02; ShipAct = 0xD03
  ShipRef = 0xD20      # REFR over SureAI's toy ship 03CFD0 in Fortress Rockwatch, off until he is dead
  ShipGlow = 0xD21; ShipMist = 0xD22; BossMarker = 0xD23
  # the visions' refs (07)
  VisCageCover = 0xD24; VisCageCoverBack = 0xD25; VisBedCover = 0xD26
  VisCorvanBed = 0xD28; VisIsraBed = 0xD2A; VisIsraOut = 0xD2C; VisChair = 0xD2D
  VisLookPillow = 0xD2F; VisLookShip = 0xD30; VisBedLamp = 0xD33; VisBedLampLight = 0xD34
  VisCageFlash = 0xD35; VisGemGlow = 0xD36; VisViewCage = 0xD37; VisViewBed = 0xD38; VisViewShip = 0xD39; VisRoomLight = 0xD3A
  VisChange = 0xD3B; VisChangeMist = 0xD3C; VisThroneCover = 0xD3D; VisShadeThrone = 0xD3E; VisShadeShip = 0xD3F
  VisMageThrone = 0xD41; VisMageOut = 0xD42; VisViewThrone = 0xD43; VisSteps = 0xD44; VisSeat = 0xD45; VisChangeFlash = 0xD46; VisShadeCage = 0xD47; VisManCage = 0xD49   # D48 burned: the same marker, a little off
  SignParent = 0xD40   # REFR XMarker in the marketplace; disabling it takes both "closed" signs down
}

# The visions' lines: scene, first ID, how many. Saves know these IDs, so a scene keeps its first one.
foreach ($sc in @(@('Circle', 0xC30, 10), @('Lamp', 0xC46, 9), @('Throne', 0xC58, 8), @('Name', 0xC68, 10))) { for ($n = 1; $n -le $sc[2]; $n++) { $ID["Vis$($sc[0])$n"] = $sc[1] + 2 * ($n - 1); $ID["Vis$($sc[0])Info$n"] = $sc[1] + 2 * ($n - 1) + 1 } }

function Read-Text([string]$p) { if (-not (Test-Path -LiteralPath $p)) { throw "missing: $p" }; ([IO.File]::ReadAllText($p)) -replace "`r`n", "`n" }
function Write-Text([string]$p, [string]$t) {
  $d = Split-Path -Parent $p; if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
  [IO.File]::WriteAllText($p, $t, $enc)
}
function Fk([int]$n) { '{0:X6}:{1}' -f $n, $ESP }
function F([double]$v) { if ([Math]::Abs($v) -lt 1e-7) { $v = 0 }; $v.ToString('0.######', $inv) }
function D([string]$s) { [double]::Parse($s.Trim(), $inv) }
function Sub([string]$t, [string]$pattern, [string]$with, [int]$expect = 1) {
  $n = [regex]::Matches($t, $pattern, 'Multiline').Count
  if ($n -ne $expect) { throw "expected $expect match(es) of /$pattern/, found $n" }
  if ($with -match '\$(?![1-9])') { throw "replacement contains a literal dollar sign: $with" }
  [regex]::Replace($t, $pattern, $with, 'Multiline')
}
function English([string]$s, [string]$indent) {
  if ($s.Contains('\')) { throw "backslash in text: $s" }
  "${indent}TargetLanguage: English`n${indent}Values:`n${indent}- Language: English`n${indent}  String: `"$($s.Replace('"', '\"'))`"`n"
}
function Name-Block([string]$t, [string]$s) {
  $m = [regex]::Match($t, '(?m)^Name:\n(?:  [^\n]*\n)*'); if (-not $m.Success) { throw 'no Name block' }
  $t.Remove($m.Index, $m.Length).Insert($m.Index, "Name:`n$(English $s '  ')")
}
function Split-Refs([string]$block) { [regex]::Split($block, '(?m)^(?=- MutagenObjectType: )') | Where-Object { $_ -match '^- MutagenObjectType: ' } }
function Get-Ref([string]$cellText, [string]$formKey) {
  $hit = @(Split-Refs $cellText | Where-Object { $_ -match "(?m)^  FormKey: $([regex]::Escape($formKey))$" })
  if ($hit.Count -ne 1) { throw "$formKey found $($hit.Count) times" }
  $hit[0].TrimEnd("`n") + "`n"
}
function Cell-Header([string]$cellText) {
  $m = [regex]::Match($cellText, '(?m)^(NavigationMeshes|Persistent|Temporary):'); if (-not $m.Success) { throw 'cell without child groups' }
  $cellText.Substring(0, $m.Index)
}
# Base record FormKey -> "<group>/<EditorID>"
function Build-Index([string[]]$groups) {
  $map = @{}
  foreach ($root in 'Skyrim', 'EnderalFS') { foreach ($g in $groups) {
    $p = Join-Path $ref "$root\$g"; if (-not (Test-Path $p)) { continue }
    foreach ($f in [IO.Directory]::GetFiles($p, '*.yaml')) {
      $m = [regex]::Match([IO.Path]::GetFileNameWithoutExtension($f), '^(.+) - ([0-9A-F]{6})_(.+)$')
      if ($m.Success) { $map["$($m.Groups[2].Value):$($m.Groups[3].Value)"] = "$g/$($m.Groups[1].Value)" }
    } } }
  $map
}
# The stall's door and where one stands in front of it. RiftenDoorLoad01: 43 of SureAI's pairs put
# the arrival 36-93 units along the door's own heading, facing the same way.
$STALL_DOOR = '0CC545:Skyrim.esm'; $STALL_POS = @(2509.729, 1496.1332, -370.44235); $STALL_ROT = 4.285401
$fkPlayer = '000014:Skyrim.esm'; $fkMQ06 = '02EBA4:Skyrim.esm'; $fkBoss = '03D7CE:Skyrim.esm'
function Find-Record([string]$root, [string]$group, [string]$hex) {
  # The one file of a record in a serialized tree, by group folder and FormID.
  $hits = @(Get-ChildItem -LiteralPath (Join-Path $root $group) -Filter "*${hex}_*" -File)
  if ($hits.Count -ne 1) { throw "expected one $group record $hex under $root, found $($hits.Count)" }
  $hits[0].FullName
}
function Assert-NotOverridden([string]$hex, [string]$master, [string[]]$except = @()) {
  # Guardrail 5: the copy must come from the WINNING plugin. Fails if FS or any serialized mod
  # (other than those named) also carries the record.
  $roots = @((Join-Path $ref 'EnderalFS')) + @(Get-ChildItem (Join-Path $repo 'reference\mods') -Directory | Where-Object { $except -notcontains $_.Name } | ForEach-Object { $_.FullName })
  foreach ($r in $roots) {
    $hit = @(Get-ChildItem -LiteralPath $r -Recurse -Filter "*${hex}_${master}*" -ErrorAction SilentlyContinue)
    if ($hit.Count) { throw "$hex`:$master is also carried by $r ($($hit[0].Name)): build from that copy instead" }
  }
}
function Cond([string]$type, [string[]]$lines, [string]$op, [double]$value, [bool]$or = $false) {
  $t = "- MutagenObjectType: ConditionFloat`n"
  if ($op -and $op -ne 'EqualTo') { $t += "  CompareOperator: $op`n" }
  if ($or) { $t += "  Flags:`n  - OR`n" }
  $t += "  Data:`n    MutagenObjectType: $type`n"
  foreach ($l in $lines) { if ($l) { $t += "    $l`n" } }
  if ($value -ne 0) { $t += "  ComparisonValue: $($value.ToString($inv))`n" }
  $t
}
function Cond-Stage([string]$quest, [string]$op, [int]$v, [bool]$or = $false) { Cond 'GetStageConditionData' @("Quest: $quest") $op $v $or }
function Cond-Global([string]$glob, [int]$v, [bool]$or = $false) { Cond 'GetGlobalValueConditionData' @("Global: $glob") '' $v $or }
function Cond-PlayerHas([string]$item, [string]$op, [int]$v) { Cond 'GetItemCountConditionData' @('RunOnType: Reference', "Reference: $fkPlayer", "ItemOrList: $item") $op $v }
function Responses-Block([string[]]$lines) {
  $resp = "Responses:`n"; $num = 0
  foreach ($line in $lines) {
    $num++
    $resp += "- EmotionValue: 50`n  ResponseNumber: $num`n  Unknown2: 0x000000`n  Flags:`n  - UseEmotionAnimation`n  Unknown3: 0x000000`n  Text:`n$(English $line '    ')  ScriptNotes: ''`n  Edits: ''`n"
  }
  $resp
}
function Fragment-Block($fragment) {
  if (-not $fragment) { return '' }
  $pex = Join-Path $repo "src\HollowMan\Scripts\compiled\$($fragment.Script).pex"
  if (-not (Test-Path -LiteralPath $pex)) { throw "compile $($fragment.Script).psc first: $pex" }
  $t = "VirtualMachineAdapter:`n  Scripts:`n  - Name: $($fragment.Script)`n"
  if ($fragment.ContainsKey('Props') -and $fragment.Props.Count) {
    $t += "    Properties:`n"
    foreach ($p in $fragment.Props) { $t += "    - MutagenObjectType: ScriptObjectProperty`n      Name: $($p.Name)`n      Object: $($p.Object)`n" }
  }
  $t + "  ScriptFragments:`n    MutagenObjectType: ScriptFragments`n    FileName: $($fragment.Script)`n    $($fragment.When):`n      ExtraBindDataVersion: 1`n      ScriptName: $($fragment.Script)`n      FragmentName: Fragment_0`n"
}
function Info-Text([int]$id, [string[]]$lines, [string]$conds, [string]$prev = 'Null', [string]$flags = '', [int[]]$links = @(), $fragment = $null) {
  if (-not $conds.StartsWith('- MutagenObjectType: ConditionFloat')) { throw ('info {0:X3} has no conditions' -f $id) }
  $t = "FormKey: $(Fk $id)`n" + (Fragment-Block $fragment)
  if ($flags) { $t += "Flags:`n  Flags:`n" + (($flags -split ',' | ForEach-Object { "  - $($_.Trim())`n" }) -join '') } else { $t += "Flags: {}`n" }
  $t += "PreviousDialog: $prev`nFavorLevel: None`n"
  if ($links.Count) { $t += "LinkTo:`n" + (($links | ForEach-Object { "- $(Fk $_)`n" }) -join '') }
  $t + (Responses-Block $lines) + "Conditions:`n" + $conds
}
function Topic-Dir([int]$id, [string]$edid) { Join-Path $tree ('DialogTopics\{0} - {1:X6}_{2}' -f $edid, $id, $ESP) }
function Write-Info([string]$dir, [int]$id, [string]$text) { Write-Text (Join-Path $dir ('Responses\{0:X6}_{1}.yaml' -f $id, $ESP)) $text }
function Write-PlayerTopic([int]$id, [string]$edid, [string]$prompt, [int]$branch, [int]$quest) {
  $dir = Topic-Dir $id $edid
  if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
  $nameBlock = ''; if ($prompt) { $nameBlock = "Name:`n$(English $prompt '  ')" }
  Write-Text (Join-Path $dir 'RecordData.yaml') ("FormKey: $(Fk $id)`nEditorID: $edid`n${nameBlock}Branch: $(Fk $branch)`nQuest: $(Fk $quest)`nSubtypeName: CUST`n")
  $dir
}
function Write-Branch([int]$id, [string]$edid, [int]$quest, [int]$topic, [string]$flag = 'TopLevel') {
  Write-Text (Join-Path $tree ('DialogBranches\{0} - {1:X6}_{2}.yaml' -f $edid, $id, $ESP)) "FormKey: $(Fk $id)`nEditorID: $edid`nQuest: $(Fk $quest)`nCategory: Player`nFlags:`n- $flag`nStartingTopic: $(Fk $topic)`n"
}
function Write-BarkTopic([int]$id, [string]$edid, [int]$quest, [string]$category, [string]$subtype, [string]$subtypeName) {
  $dir = Topic-Dir $id $edid
  if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
  Write-Text (Join-Path $dir 'RecordData.yaml') "FormKey: $(Fk $id)`nEditorID: $edid`nQuest: $(Fk $quest)`nCategory: $category`nSubtype: $subtype`nSubtypeName: $subtypeName`n"
  $dir
}
function Path-Of([string]$group, [string]$edid, [int]$id) { Join-Path $tree ('{0}\{1} - {2:X6}_{3}.yaml' -f $group, $edid, $id, $ESP) }
function Placed([int]$id, [string]$edid, [string]$base, [string]$pos, [string]$rot, [bool]$off = $false, [bool]$npc = $false, [int]$parent = 0) {
  $raw = 1024; if ($off) { $raw = 3072 }
  $type = 'PlacedObject'; if ($npc) { $type = 'PlacedNpc' }
  $t = "- MutagenObjectType: $type`n  FormKey: $(Fk $id)`n  MajorRecordFlagsRaw: $raw`n  EditorID: $edid`n  SkyrimMajorRecordFlags:`n  - 0x400`n"
  if ($off) { $t += "  - InitiallyDisabled`n" }
  $t += "  Base: $base`n"
  if ($parent) { $t += "  EnableParent:`n    Reference: $(Fk $parent)`n" }
  $t += "  Placement:`n    Position: $pos`n"
  if ($rot) { $t += "    Rotation: $rot`n" }
  $t += "  MajorFlags:`n  - Persistent`n"
  if ($off) { $t += "  - InitiallyDisabled`n" }
  $t
}
function Write-Seq {
  $quests = @(Get-ChildItem -LiteralPath (Join-Path $tree 'Quests') -Filter '*.yaml' | Where-Object { (Read-Text $_.FullName) -match '(?m)^- StartGameEnabled$' } | ForEach-Object { [Convert]::ToInt32([regex]::Match($_.Name, ' - ([0-9A-F]{6})_').Groups[1].Value, 16) } | Sort-Object)
  $masters = ([regex]::Matches((Read-Text (Join-Path $tree 'RecordData.yaml')), '(?m)^  - Master: ')).Count
  if ($masters -ne 2) { throw "expected 2 masters in the header (Skyrim, FS), found $masters" }
  $bytes = @(); foreach ($q in $quests) { $bytes += [BitConverter]::GetBytes([uint32](($masters -shl 24) -bor $q)) }
  $seqDir = Join-Path $repo 'src\HollowMan\SEQ'
  [IO.File]::WriteAllBytes((Join-Path $seqDir ($ESP -replace '\.esp$', '.seq')), [byte[]]$bytes)
  "SEQ lists $(($quests | ForEach-Object { '{0:X3}' -f $_ }) -join ', ') with plugin index $masters"
}
$seenId = @{}; foreach ($k in $ID.Keys) { $n = $ID[$k]; if ($seenId.ContainsKey($n)) { throw ('{0} and {1} share {2:X3}' -f $k, $seenId[$n], $n) }; $seenId[$n] = $k }
$shopFile = Join-Path $tree "Cells\8\4\_THM_IsraShop - 000800_$ESP\RecordData.yaml"
# Refs of ours in a cell 01 or 05 writes: an earlier run's copies are replaced.
function Merge-Refs([string]$cellOut, [string[]]$keys, [string]$refs) {
  $cellText = Read-Text $cellOut
  foreach ($k in $keys) { $cellText = [regex]::Replace($cellText, "(?m)^- MutagenObjectType: \w+\n  FormKey: $([regex]::Escape((Fk $ID[$k])))\n(?:  [^\n]*\n)*", '') }
  Write-Text $cellOut (Sub $cellText '^Persistent:\n' "Persistent:`n$refs")
}
