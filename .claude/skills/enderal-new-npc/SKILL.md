---
name: enderal-new-npc
description: Add a new NPC to Enderal SE in a plugin that ships no assets — face and voice through a Traits template, a vendor with its own faction, merchant chest and CustomMerchandise-style stock hook, leveled stock gated by level or by a Global, placement as a persistent ref at his furniture, and removal at a main-quest point through an enable parent. Use when the user wants a new character, merchant, trainer or quest-giver, or wants to change what an NPC sells.
---

# A new NPC (no FaceGen; borrowed voice)

Generator: `src/SunfiresLight/tools/02-sunwright-npc.ps1` (Magister Adrian Sunwright). Its header
lists every record and why it has that shape. Copy it.

## Face and voice: a Traits template

**To give them recorded lines of their own, use the `enderal-voice-lines` skill** once the dialogue text
is settled. Voice files are looked up by plugin, voice type and line, so sharing SureAI's voice type is
fine (Adrian keeps `VT_Male_Magister`). Give them a new VoiceType, and take them out of the
`IsVoiceActor*` faction, when they must not say SureAI's lines in the old voice (Talia,
`_TWW_VT_Talia`): every line they keep then needs a recording.

A new `NPC_` needs FaceGen named after its own FormID, and a plugin without assets gets the
dark-face bug. Copy an existing NPC **verbatim** and change:

- FormKey, EditorID, `Name`
- `Configuration.TemplateFlags: [Traits]` + `Template: <that NPC>`. That borrows race, face,
  head parts, FaceGen **and voice type**.
- factions, packages, script, inventory (these stay your own)

Pick a template the player rarely sees, since he will look identical to it. Adrian uses an
unnamed Arcanist enabled only for the MQ06 ceremony (`0FE20E`). Check what the template's voice
type and voice-actor faction bring (here `VT_Male_Magister` and the Magister barks). Remove any
package the template carries for a quest scene (the MQ17 dump package).

## A vendor

| Record | Copied from | Change |
|---|---|---|
| Vendor faction | a shop faction such as Torius's `SuntempleAlchemyFaction 0F76C8` | buy/sell list (`VendorItemsSpells 0937A1`), `VendorLocation` = his cell, merchant chest |
| Merchant chest | that merchant's chest (`_00E_Merchant_STTurious 118050`) | gold, and **one entry: his own hook** |
| `_<Prefix>_<Name>_CustomMerchandise` | the shape of SureAI's 67 empty hooks | `UseAll`; compatibility patches add to this |
| Stock lists | | hung on the hook |

- Gate a tome on **player level** with the leveled entry's `Level`, read from the tome's
  EditorID prefix (`_18E_` = level 18). Flags: `CalculateFromAllLevelsLessThanOrEqualPlayer` + `UseAll`.
- Gate stock on **a quest** by putting a `Global:` on its list. The Global's value is the
  chance of yielding nothing: 100 is off and 0 is on. Set it to 0 from the reward fragment, then
  `MerchantChest.AddItem(StockList)` so it shows at once instead of after the 2-day restock.
- The chest ref is persistent and placed out of sight (under the floor beneath him).
- **Opening hours**, and trespass lines after closing: the `enderal-shop-hours` skill.
- The barter line is a dialogue topic whose fragment calls `ShowBarterMenu()` (`enderal-dialogue`).

## Placement

- Persistent `ACHR` in his cell, **at his furniture** (read the furniture ref's position from
  the cell; the NPC's daily package uses it, see `enderal-npc-scene`). Don't place him on a
  navmesh island the door can't reach.
- **Leaving the world with the story:** give the ref `EnableParent` = a marker the main quest
  enables, with `SetEnableStateToOppositeOfParent`. For the Sun Temple that is
  `MQ17_Temple_Destruction_marker 14BDAD`: he vanishes at the purge like the other keepers, and
  no Enderal list is overridden.

## Checks before handing to the user

- Grep the NPC's English name across `reference/base` for collisions.
- Assert the stock counts in the generator, e.g. "37 tomes below Master" (once, a count
  assumption of 36 was wrong).
- In game, use `player.additem <LVLI> 1` to prove a list yields, and open the barter menu.
  Vendor stock is cached in the save.
