# Testing: quest flags, Papyrus logs and crash logs

> Moved out of [`CLAUDE.md`](../../CLAUDE.md) on 2026-12-20 to keep that file short; the text is
> unchanged. "Above", "below" and "guardrail N" refer to `CLAUDE.md`, which keeps a
> one-line summary of each rule here.

> **A quest flag does not gate a quest script.** **[verified in-game 2026-08-07]** Clearing
> `Start Game Enabled` on a quest looks like the way to stop its script running, and it is not: the
> script's `OnInit` — and any `RegisterForSingleUpdate` inside it — still fires. Apocalypse's
> `WB_PopulateLists_Quest` was rebuilt with `DNAM` flags `0x0110` (`RunOnce` set, `StartGameEnabled`
> clear, read straight out of the binary), and a **brand-new game** still logged 685 ×
> `Cannot call AddForm() on a None object` from its `OnUpdate`.
>
> To stop a ported mod's script doing work, **make the work empty** — clear the FormLists it
> iterates, so `GetSize()` returns 0 — rather than trying to stop the script from running. And
> **find every entry point first**: 2 of Apocalypse's 206 compiled scripts mention `PopulateLists`,
> and the second was the MCM's "Repopulate" button driving the same loop over a *duplicate* set of
> six FormLists. Fixing only the obvious one leaves a button that reproduces the bug on demand.
> `grep` the mod's whole script set for the symbol before choosing where to cut.

### Papyrus logging: the INI that counts is MO2's, and the log lands in SKYRIM's folder

**[verified 2026-08-07]** Two separate traps, and together they make it look like Papyrus logging is
broken.

1. **MO2 profiles set `LocalSettings=true`**, so the game reads
   `<modlistRoot>\profiles\<profile>\Enderal.ini` — **not** the copy in
   `Documents\My Games\Enderal Special Edition\`. Enabling logging in the Documents copy does
   nothing. Set `bEnableLogging=1` **and `bEnableTrace=1`** in the profile INI's `[Papyrus]` section;
   without trace, `Debug.Trace` output — which is most of what a mod prints — is suppressed. Leave
   `bEnableProfiling=0`; it is a heavy frame cost.
2. **The log is written to `Documents\My Games\Skyrim Special Edition\Logs\Script\Papyrus.0.log`** —
   Skyrim's folder, the same place the SKSE and crash logs go, even though the INIs and saves live
   under Enderal's.

Turn both settings back to `0` afterwards; a long session produces a very large file.

### Crash logs are written to the SKYRIM SE folder, not Enderal's

**[verified]** Crash Logger SSE (and the other SKSE plugin logs — `skse64.log`, `EnderalSE.log`,
`po3_*.log`) land in:

```
C:\Users\<you>\Documents\My Games\Skyrim Special Edition\SKSE\crash-<timestamp>.log
```

**not** `…\My Games\Enderal Special Edition\SKSE\`, which holds only the INIs and saves. Looking in
the Enderal folder and finding nothing is what makes a crash look like it produced no log at all —
it did. Read the newest `crash-*.log` by mtime and check `Working Directory:` says Enderal before
trusting it.

Two fields to read first, before the call stack:

| Field | Means |
|---|---|
| `PLUGINS: Total: 0` | crashed **during** file loading — the data handler never populated. Suspect the plugin header/masters, not records |
| `PLUGINS: Total: <n>` with a full list | plugins loaded fine; it is a content or runtime problem |

**No `crash-*.log` at all?** Crash Logger does not catch every crash. Windows still writes
`%LOCALAPPDATA%\CrashDumps\SkyrimSE.exe.<pid>.dmp` and an Application event naming the failing module;
the `crash-dump` skill reads both. **[verified 2027-01-02]**

The plugin list in a `.ess` save is a second, independent source for what the engine actually
loaded — useful when the game will not start at all.
