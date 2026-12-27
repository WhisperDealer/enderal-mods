#requires -Version 5.1
<#
.SYNOPSIS
  The red light in a mad ghost's eyes (visions 14, 18, 19, 21 and 23): an art object and the visual effect that plays it, for a
  woman and for a man.
  Any order. eye-glow-nif.py writes the meshes.

.DESCRIPTION
  SetEyeTexture brings only SureAI's dull pink iris, not the glow of their possessed eyes' mesh, and a vision lays a blue tint
  over the picture: the user never saw it. The scripts find the effect with GetFormFromFile, so running saves have it too.
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'tww-common.ps1')
foreach ($e in @(
    @('Female', $ID.MadEyesArt, $ID.MadEyesFX, @('_TWW_CellarVision', '_TWW_SongVision', '_TWW_WardenVision')),
    @('Male', $ID.MadEyesManArt, $ID.MadEyesManFX, @('_TWW_KitchenVision', '_TWW_LettersVision')))) {
  $sex, $art, $fx, $scripts = $e
  if (-not (Test-Path (Join-Path $repo "src\WritingOnTheWall\Meshes\MasterTomes\TWW_MadEyes$sex.nif"))) { throw 'run eye-glow-nif.py first' }
  foreach ($s in $scripts) { if ((Read-Text (Join-Path $repo "src\WritingOnTheWall\Scripts\source\$s.psc")) -notmatch ('0x{0:X6}, "Master Tomes - The Writing on the Wall\.esp"' -f $fx)) { throw "$s does not name the effect $('{0:X3}' -f $fx)" } }
  Write-Text (Path-Of 'ArtObjects' "_TWW_MadEyes${sex}Art" $art) "FormKey: $(Fk $art)`nEditorID: _TWW_MadEyes${sex}Art`nObjectBounds:`n  First: -5, 5, 0`n  Second: 5, 10, 6`nModel:`n  File: MasterTomes\TWW_MadEyes$sex.nif`nType:`n- MagicCasting`n"
  Write-Text (Path-Of 'VisualEffects' "_TWW_MadEyes${sex}FX" $fx) "FormKey: $(Fk $fx)`nEditorID: _TWW_MadEyes${sex}FX`nEffectArt: $(Fk $art)`n"
}
'mad eyes: art objects and effects written'
