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
. (Join-Path $PSScriptRoot 'tsc-common.ps1')
foreach ($e in @(
    @('Female', $ID.MadEyesArt, $ID.MadEyesFX, @('_TSC_CellarVision', '_TSC_SongVision', '_TSC_WardenVision')),
    @('Male', $ID.MadEyesManArt, $ID.MadEyesManFX, @('_TSC_KitchenVision', '_TSC_LettersVision')))) {
  $sex, $art, $fx, $scripts = $e
  if (-not (Test-Path (Join-Path $repo "src\SilentCloister\Meshes\MasterTomes\TSC_MadEyes$sex.nif"))) { throw 'run eye-glow-nif.py first' }
  foreach ($s in $scripts) { if ((Read-Text (Join-Path $repo "src\SilentCloister\Scripts\source\$s.psc")) -notmatch ('0x{0:X6}, "Master Tomes - The Silent Cloister\.esp"' -f $fx)) { throw "$s does not name the effect $('{0:X3}' -f $fx)" } }
  Write-Text (Path-Of 'ArtObjects' "_TSC_MadEyes${sex}Art" $art) "FormKey: $(Fk $art)`nEditorID: _TSC_MadEyes${sex}Art`nObjectBounds:`n  First: -5, 5, 0`n  Second: 5, 10, 6`nModel:`n  File: MasterTomes\TSC_MadEyes$sex.nif`nType:`n- MagicCasting`n"
  Write-Text (Path-Of 'VisualEffects' "_TSC_MadEyes${sex}FX" $fx) "FormKey: $(Fk $fx)`nEditorID: _TSC_MadEyes${sex}FX`nEffectArt: $(Fk $art)`n"
}
'mad eyes: art objects and effects written'
