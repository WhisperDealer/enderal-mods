---
name: enderal-shop-hours
description: Give a shop, house or other interior of ours opening hours in Enderal SE without the Creation Kit - the player is trespassing after closing time, the NPC speaks their own three escalating trespass lines, and normal greetings, topics and barter are blocked until the place opens, with an exception while a quest needs the player there. Use when the user wants a shop to close at night, a room to become a trespass at certain hours or after an event, trespass or "get out" lines for an NPC, or an NPC who won't talk or trade after hours.
---

# A place that closes

Worked example, all of it seen in game 2027-01-01: Isra's shop in The Hollow Man. Copy from it (guardrail 4):

| Part | Where |
|---|---|
| owner of the cell | `src/HollowMan/tools/01-shop-cell.ps1` |
| the script's marker and properties | `04-isra-npc.ps1` |
| lines, greetings, topics | `05-hollow-quest.ps1` |
| the script | `src/HollowMan/Scripts/source/_THM_ShopHours.psc` |

## 1. Trespass by the clock

- **The cell needs an `Owner`.** Without one nobody can trespass in it. Use the NPC's own vendor faction (`CanBeOwner`), and keep the
  `PublicArea` flag: that is the open state.
- **A script calls `Cell.SetPublic`** at opening and closing. It sits on a persistent XMarker with a FormID of its own. `Refresh()` runs
  from `OnInit`, `OnCellAttach` and `OnUpdateGameTime`, and registers for the next change, so it works while the player waits inside.
- **Ask what the quest needs.** A scene that moves the clock, or a hand-in, can turn the player into a trespasser halfway. Isra's script counts
  them as a guest between two stages, and the quest script calls `Refresh()` when the first is set.

An existing save picks all of this up.

## 2. The lines

One topic, `Category: Combat`, `Subtype: Trespass`, `SubtypeName: TRES`, with an info for each of the engine's three warnings:
`GetIsID`, `IsTrespassing` == 1 run on `Target`, `GetTrespassWarningLevel` == 1, 2 or 3. SureAI's shape is
`ForgottenStoriesMiscDialogue_Trespass 02EE83`. After the third the NPC may turn hostile.

Write them for this NPC: what can they really threaten? (Isra sells forbidden books, so never the guards.) A second set after
their quest is worth it. The user approves the wording before anything is recorded (`enderal-voice-lines`). Record a set of
three as one read, and check by hand where the splitter cut it.

## 3. No conversation after hours

The warnings alone do not stop the player from talking and trading. All three are needed:

- every normal Hello gets `IsTrespassing` == 0 on `Target`;
- so does every topic a conversation **starts** from. Leave the follow-up topics alone, or a talk begun before closing breaks off;
- one Hello for the trespasser, flagged `Goodbye`, with `IsInDialogueWithPlayer` == 1 and `IsTrespassing` == 1. `ResponseData:` borrows
  the first warning with its recording, so there is nothing new to voice. It goes **last** in the greeting chain (`enderal-dialogue`).

## 4. Tell the user what it does besides

- The place's loose items and bed are now owned: taking them is theft at any hour.
- No crime faction on the NPC means no bounty is set up. Adding one changes every crime against them, so ask.
- Anything handed in to this NPC now has to wait for opening time. Put the hours on the mod page and in the README.
- The NPC's schedule is separate. Isra sits up until 22:00 and is asleep after that, so the lines are best tested between 20:00 and 22:00.

## 5. Test

`verify-thm.ps1` asserts the owner, the flag and the script; give another mod's verifier the same check. In game: enter by day and crouch (no
trespass); wait past closing (trespass, then three warnings); click the NPC (one line, no menu); wait past opening (all normal again);
run the quest scene close to closing time. `set gamehour to 17` sets the clock.
