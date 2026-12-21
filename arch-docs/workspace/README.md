# How this repo's tooling works

What a session needs to know about the workspace's own tools, moved out of `CLAUDE.md` on
2026-12-20 (it keeps a one-line summary of each rule). Game knowledge lives in
[`../enderal/`](../enderal/README.md).

| Document | Covers |
|---|---|
| [`spriggit-and-reference-trees.md`](spriggit-and-reference-trees.md) | Why the release is `EnderalSE`, why Spriggit is pinned at 0.40.0 and how to unpin it safely, the real Bethesda masters, and the null-FormKey NAVI round-trip failures |
| [`papyrus-toolchain.md`](papyrus-toolchain.md) | The three Papyrus source trees, why `-i` is first-wins and Enderal must be first, the flags file, `_00E_` scripts |
| [`testing-and-logs.md`](testing-and-logs.md) | Why a quest flag does not gate a quest script, where Papyrus and crash logs actually land, which INI counts under MO2 |
| [`cell-and-npc-authoring.md`](cell-and-npc-authoring.md) | Refs inside cell YAML, adding one object to a cell, Traits-template NPCs, door pairs, the Sun Temple's fake doors, rotation order, mirroring and dressing rooms, navmesh in YAML, exterior-cell scaffolding |
| [`guardrail-case-studies.md`](guardrail-case-studies.md) | The full stories behind guardrails 12 (regenerate the tree) and 13 (find the reproduction outside your code) |
