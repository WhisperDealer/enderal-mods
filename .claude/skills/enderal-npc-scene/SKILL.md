---
name: enderal-npc-scene
description: Make an Enderal NPC do things without the Creation Kit — a daily routine at a piece of furniture, walking to a spot, casting a spell with the two-handed ritual animation, refusing activation with "This person is busy." during a scene, then speaking to the player first — plus quest aliases on placed refs, quest markers, and checking a hand-written navmesh. Use when the user wants an NPC to move, use furniture, cast, react, take part in a scripted moment, or when an NPC sits/teleports/stands still instead.
---

# NPC behaviour and scripted scenes in Spriggit YAML

Worked example, seen working in game on 2026-12-03: Adrian Sunwright's experiment in
**The Sunfire's Light**. Records come from `src/MasterTomes/tools/02-sunwright-npc.ps1`
(packages `A09`/`A0A`/`A0B`, NPC script) and `07-sunfire-quest.ps1` (markers, spell, quest).
The scene script is `src/MasterTomes/Scripts/source/_SFL_SunfireExperiment.psc`.

## Packages: copy SureAI's, never invent

Copy a working package file, change `FormKey`/`EditorID`, its targets, and its `Conditions`. Put
them on the NPC's `Packages:` list; the **first package whose conditions pass wins**, so order matters.

| Need | Copied from | Notes |
|---|---|---|
| Use furniture all day (enchanter, bench) | `UseFurnitureNoIdleChatter 141D7B` | target = the furniture **ref** |
| Walk to a spot | `_00E_DijaamWalkToDesk_Pkg 13C401` (Travel) | **remove its `OwnerQuest`**: with it, the package never ran |
| Cast a spell at something | `MQ11a_SC25_DalGalarUseSpell 0EADC3` (UseMagic, template `0504F5`) | data key 3 = the spell, key 4 = target ref (an XMarker works) |

Gate each package on the quest stage (`GetStageConditionData`), with **no gaps**. The NPC must
always have a valid package. A travel package valid only at stage 25 failed in game. Valid for
25–29 it worked. Use `Flags: [OR]` for "stage < 25 OR stage ≥ 30".

**Remove nearby chairs** an NPC can wander into. Between packages, Adrian sat in a chair by his
target and stayed there. If the chair is a ref your plugin placed, drop it but burn its FormID
(the `$DROPPED` table in `03-workshop-dressing.ps1`), so later IDs don't shift.

## Test switch: make an NPC wander (to prove a navmesh)

The fastest in-game check of a room's navmesh is to let its NPC loose in it. Proven on Adrian
(2026-12-20): `02-sunwright-npc.ps1`, Global `A0E` `_SFL_DebugAdrianWander`, package `A0F`.

1. A Global, `GlobalShort`, `Data: 0`. Players never touch it, so it changes nothing for them.
2. A package that is a **verbatim copy of `SandboxInCellWandering 14BF14`** (sandbox 4096 round
   itself, template `Sandbox 01C254`). Change only FormKey and EditorID, drop `Version2`, and
   assert it still has no `Conditions:` and still says `Radius: 4096`. Add one condition:
   `GetGlobalValueConditionData` on the Global, `ComparisonValue: 1`.
3. Put it **first** in the NPC's `Packages:` list, so it wins over the routine and the scene
   packages while the switch is on.
4. In game: `set <Global> to 1`, click the NPC, `evp`. Back to normal: set it to 0 and `evp`.

What to tell the user to watch: walking into furniture or walls, stopping at a doorway, warping.
A sandbox walks to furniture and idle spots, so an empty loft may go unvisited. Walking into
things is a navmesh margin problem (`enderal-navmesh`); a spot it never reaches may be blocked
by something in the room (render it with `cell-render`).

## The two-handed ritual cast (the "master spell" wind-up and release)

It comes from the keyword **`RitualSpellEffect 0806E1`** on the spell's magic effect, and **it
plays only on a real cast by a UseMagic package**. Three `PlayIdle` attempts did not look right
in game: `IdleMagic_01`, `_00E_IdleCastMagicTwoHanded` and `IdleRitualStart`. Base the effect on a
scriptless SureAI one (`_00E_MQ11a_DalGalarRitual`) and give it the visuals of a Light Magic
ritual (`TurnUndeadFFMassSelfArea`). The user's reference for the look was the vision of
Samael resurrecting Maya near the end of the quest "Angel".

## Scene script pattern (on the quest)

```papyrus
AdrianRef.BlockActivation(True)          ; + NPC script below = "This person is busy."
AdrianRef.EvaluatePackage()              ; stage 25 -> travel package
; poll distance to the marker every 0.5 s, up to ~30 s; every 3 s, if he is seated
; (GetSitState() != 0) or no closer: MoveTo(self) + EvaluatePackage(); last resort MoveTo(marker)
SetStage(26) ; EvaluatePackage()         ; UseMagic package -> real cast
Utility.Wait(5.0) ; MiniLight.Enable()
SetStage(28) ; EvaluatePackage()
AdrianRef.BlockActivation(False)
AdrianRef.Activate(Game.GetPlayer())     ; he speaks first: his stage-28 Hello plays
```

- Start it from a TopicInfo fragment with `RegisterForSingleUpdate`, not inline: fragments must
  return quickly.
- **Never `PathToReference` from script.** It does not return while the actor has no path, and
  the quest hung.
- Trace the package and sit state at every step (`[Tag]` lines, read with `mod-test-loop`).

"This person is busy." needs a script on the NPC:

```papyrus
Scriptname _SFL_AdrianBusy Extends Actor
Event OnActivate(ObjectReference akActionRef)
	If akActionRef == Game.GetPlayer() && IsActivationBlocked()
		Debug.Notification("This person is busy.")
	EndIf
EndEvent
```

While the scene runs, hide the NPC's ordinary topics (see `enderal-dialogue`), so his first line
afterwards is the only one shown.

## A vision of the past (ghosts acting out what happened)

Worked example, verified in game 2026-12-26: the dead Arcanist, `src/MasterTomes/tools/13-visions.ps1`
and `_TSC_ArcanistVision.psc`. SureAI's effect is one call, `_00E_PlayerFunctions.GetVisionControl()
.VisionEffectNoTimestop(<FormList of ghost refs>)`; the rest is a scene script. What cost a test round:

- **`Say()` turns the speaker's head to the player.** Call `SetLookAt(target)` again just after it, and
  wrap the scene in the player script's `StopRandomHeadTracking()` / `ResumeRandomHeadTracking()`.
- **Let an idle play to its end.** `PlayIdle` returning True does not mean it was seen. Read the clip's
  length from its `.hkx` (`idledrinkpotion.hkx` is 5.67 s); SureAI's own waits are a good guide.
- **Starting and stopping the effect each take the game some seconds.** Pose the ghost before the
  start, and give the controls back before the stop.
- **To make a ghost fall where its corpse lies:** hide the corpse with `SetAlpha(0)`, read its head and
  feet with `NetImmerse.GetNodeWorldPositionX/Y`, stand the ghost at the feet, `Kill()`, a small
  `ApplyHavokImpulse` along the body, then fade one out and the other in.
- **Touching a body starts it:** a script on the NPC base with `BlockActivation` until it has played.
- Never name a Papyrus variable `length`; it is a reserved word.
- Put it on a quest of its own, and add no script property once a save runs it: use `GetFormFromFile`.

## Quest aliases and markers

- An alias can only hold a **persistent** ref. A persistent exterior ref lives in the
  worldspace's persistent `TopCell` (Vyn: `001D40`), so the plugin overrides the WRLD with that
  cell's header and only its own ref.
- Objective targets: `Targets: - {}` = alias 0, `- AliasID: 1` = alias 1 (the key is `AliasID`,
  not `Alias`).
- For a marker exactly on an object, give the objective an activator ref laid over it, not a
  nearby map marker. The first marker sat off to one side of the crystal.

## Lights and visible effects

A light ref on its own shows nothing over a small model. Pair it with a visible mesh, for example
a beam static scaled down, as the **enable child** of the light. One `Enable()` then turns both on.

## When he will not walk

If his package is running (`[Tag]` traces) and he still doesn't set off or teleports, the mesh is
the suspect. Generate and check it with the `enderal-navmesh` skill.
