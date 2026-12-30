# Dijaam Dialogue Fix

A base-game bugfix for Enderal SE. In *From Dust to Gold* (`CQ_D_01`), Dijaam sits down at the Fat Leoran's bar and
waits for you to sit too. Talk to them while still standing and the subtitle is German (*"Kommt, setzt Euch."*) over two
seconds of noise. With this plugin they say *"Come, take a seat."*

Reported by evLRise (Discord, 2026-12-15). Reproduced without the Zenderal list, on a small test list, 2026-12-30.

## Cause

INFO `139D04:Skyrim.esm` (topic `139C72`) was never finished: its English string is the German one, and its voice file
in `L - Voices.bsa` (`vt_dijaamonelys\cq_d_01_cq_d_01_d0_dijaamo_00139d04_1.fuz`) is broadband noise with no speech.
Forgotten Stories does not override it.

## Fix

One override of `139D04`: its own response is replaced by `ResponseData: 139D39:Skyrim.esm`, the same sentence as
Dijaam says it in the scene just before (`cq_d_01__00139d39_1.fuz`, clean). Text and voice both come from that line, in
every language that has it, and no SureAI audio is shipped. Conditions and the Goodbye flag are SureAI's.

- Plugin: `Enderal - Dijaam Dialogue Fix.esp`, ESL-flagged, masters `Skyrim.esm` only, no new records.
- **Works in game** (2026-12-30, on a small test list, SSE 1.7.104). Every resolvable `ResponseData` target found in
  Enderal, the Skyrim DLCs and the part of Skyrim scanned is a "shared info" topic (`IDAT`); `139D39` is a scene line
  (`SCEN`), and the engine takes it all the same.

## Test

```
coc CapitalCityBar01
prid 00139DB3
enable
moveto player
setstage CQ_D_01 5
```

Close the console for 5 s, then `setstage CQ_D_01 10`. Once Dijaam sits, talk to them without sitting down.
