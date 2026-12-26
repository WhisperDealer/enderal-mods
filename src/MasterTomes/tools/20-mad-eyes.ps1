#requires -Version 5.1
<#
.SYNOPSIS
  The red light in a mad ghost's eyes (visions 18 and 19): an art object and the visual effect that plays it.
  Any order. eye-glow-nif.py writes the mesh.

.DESCRIPTION
  SetEyeTexture brings only SureAI's dull pink iris, not the glow of their possessed eyes' mesh, and a vision lays a blue tint
  over the picture: the user never saw it. The scripts find the effect with GetFormFromFile, so running saves have it too.
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'tsc-common.ps1')
if (-not (Test-Path (Join-Path $repo 'src\MasterTomes\Meshes\MasterTomes\TSC_MadEyesFemale.nif'))) { throw 'run eye-glow-nif.py first' }
foreach ($s in '_TSC_CellarVision', '_TSC_SongVision') { if ((Read-Text (Join-Path $repo "src\MasterTomes\Scripts\source\$s.psc")) -notmatch ('0x{0:X6}, "Master Tomes\.esp"' -f $ID.MadEyesFX)) { throw "$s does not name the effect $('{0:X3}' -f $ID.MadEyesFX)" } }
Write-Text (Path-Of 'ArtObjects' '_TSC_MadEyesFemaleArt' $ID.MadEyesArt) "FormKey: $(Fk $ID.MadEyesArt)`nEditorID: _TSC_MadEyesFemaleArt`nObjectBounds:`n  First: -5, 5, 0`n  Second: 5, 10, 6`nModel:`n  File: MasterTomes\TSC_MadEyesFemale.nif`nType:`n- MagicCasting`n"
Write-Text (Path-Of 'VisualEffects' '_TSC_MadEyesFemaleFX' $ID.MadEyesFX) "FormKey: $(Fk $ID.MadEyesFX)`nEditorID: _TSC_MadEyesFemaleFX`nEffectArt: $(Fk $ID.MadEyesArt)`n"
'mad eyes: art object and effect written'
