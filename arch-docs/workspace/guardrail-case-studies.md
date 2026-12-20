# Guardrails 12 and 13: the case studies

> Moved out of [`CLAUDE.md`](../../CLAUDE.md) on 2026-12-20 to keep that file short; the text is
> unchanged. "Above", "below" and "guardrail N" refer to `CLAUDE.md`, which keeps a
> one-line summary of each rule here.

12. **A replacement plugin's tree must be reproducible from its `tools/` alone — and the only
    way to know is to WIPE IT AND RE-RUN.** **[verified 2026-08-27]** `src/<Mod>/<Mod>ESP/` is
    committed in full but is *derived*; every conversion decision that lives only in the tree is
    invisible until an upstream version bump deletes it. Bumping Apocalypse 10.2.3 → 10.3.0
    found **four** such decisions, none of them recorded as a step:

    | Hand edit | How it presented |
    |---|---|
    | the `Enderal - Forgotten Stories.esm` master, added to the header by hand | **build failure** — Spriggit cannot map an FS FormKey without it |
    | three `Dragonborn.esm` references, deleted by hand | build failure, same reason |
    | an `ADDN` NodeIndex moved off an Enderal collision | **builds clean, ships wrong** — only its verifier caught it |
    | ~32 Elder Scrolls nouns in record groups the rename script never scanned | builds clean, ships wrong |

    The two that fail loudly are the lucky ones. The other two are the reason to re-run the
    verifiers after a regeneration and to diff the result against what you last shipped, record
    by record: a hand edit and an upstream change look identical in that diff, and only the
    generators tell you which is which. **When you fix a ported record by hand, the fix is not
    done until it is a script that asserts what it changed.**

    Two traps inside the re-run itself. A merge step with an "our edit wins" rule does almost
    nothing when run over an existing tree, so a regeneration means **deleting the tree first**.
    And a rename pass that scans a hand-picked list of record groups will report *"all renames
    matched"* while leaving every string in the groups it never opened — scan them all, and let
    the per-rename assertion prove each one landed.

13. **Find the reproduction that does NOT involve your code before you debug your code.**
    **[verified 2026-09-03]** A player reported Triumvirate's *Force of Nature* leaving them
    invisible — transformed, attacking and casting normally, with no body. It cost **three fix
    attempts, two of them shipped**, and it was never this repo's bug. Two observations settled it,
    and both were available on day one:

    | Observation | What it exonerates |
    |---|---|
    | **Reloading a save mid-transform renders the model correctly** | every *record* — race, skin ARMO, armature, mesh, BSA. A fresh actor build draws them perfectly, so nothing static is wrong |
    | **`player.setrace <EditorID>` from the console reproduces it** | every *script* — no mod code runs, so the fault is in the host's live race-switch path |

    Between them there was nothing of ours left to blame. Ask for that pair of tests **first**;
    they cost the reporter a minute and they bound the search before you open a single record.
    Note `setrace` takes an **EditorID, not a FormID** — passing the FormID `help` prints returns
    "race id doesn't exist", which reads like the race is broken and is just wrong syntax.

    **A working sibling is the best control you have.** Triumvirate has exactly two player
    transformations. Wildshape rendered and Force of Nature did not, and the difference was not
    subtle once looked for: Wildshape's race is a `Critter` creature race, Force of Nature's is
    humanoid (`DefaultMale.hkx`, head parts, tint masks) — and RaceMenu/NiOverride, which the
    reporter's Papyrus log showed failing to bind and throwing `Cannot call OnChangeRace()` on
    **every** player race change, owns body rendering for humanoid actors only. Enumerate the
    feature's siblings and ask what separates the broken one from the working one.

    **Turn Papyrus logging on early, and read it for your own script too.** The log named the
    culprit *and* caught a defect in the fix: the armour strip threw
    `Cannot cast from None to Form[]` because an `ActiveMagicEffect` restored from a save comes
    back detached (`[None]`) and reading its `Form[]` variable fails before any guard helps — so
    the restore aborted and left the player's gear off. It also showed that strip firing 31
    unequip events per cast and setting off 45 errors in an unrelated mod's `OnObjectUnequipped`
    handler. None of that is visible from the records.

    **The trap that made this expensive: two proven archetypes agreeing that a mechanism is real
    is good evidence about the MECHANISM, and none at all that it is THIS bug.** Both Bethesda's
    `PlayerWerewolfChangeScript` and SureAI's `LycantropheTransformSC` unequip gear immediately
    after `SetRace`, so "worn armour suppresses the race skin" looked well founded — and it was
    real, and it was not the bug. Guardrail 3 says prefer the proven archetype when *authoring*;
    it does not license using one as a diagnosis. A fix that fails its test is wrong however good
    its reasoning, and keeping it "belt and braces" is how a second defect ships. Revert it.

    **When the fault is outside the mod, withhold rather than work around.** Enderal lists are
    large and a conversion cannot fix another mod's race handling. Force of Nature was removed
    from its leveled lists and vendor hooks — records intact, nothing deleted, re-enabling is one
    entry, and the withhold script carries the exact line — and the patched script was dropped
    entirely rather than carrying unproven changes against the transformation that *does* work.
    Same shape as the Apocalypse summons: ship what has been tested, keep the rest as a testing
    backlog. And assert **both** halves in the verifier — that the withheld item is unreachable
    *and* that its working sibling still is — or the next tree regeneration silently undoes one.
