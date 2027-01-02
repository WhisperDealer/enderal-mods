---
name: crash-dump
description: Find out why Enderal crashed, and whether our mod did it, when Crash Logger wrote nothing - read the Windows crash dump (.dmp) for the failing module, instruction and call chain, check whether our DLL was involved, and trace it to the mod and setting responsible. Use when the user says the game crashed, froze to desktop or CTD'd during a test, or asks which mod caused a crash.
---

# Reading a crash

A crash right after our change is ours until shown otherwise. It may still not be: show which.

## 1. What was recorded

```powershell
Get-WinEvent -FilterHashtable @{LogName='Application';Id=1000;StartTime=(Get-Date).AddDays(-60)} |
  Where-Object { $_.Message -match 'SkyrimSE' } |
  ForEach-Object { $_.TimeCreated; ($_.Message -split "`n")[0..9] }
```

This names the failing module and offset, and shows whether the same crash happened before. Check the
path in it: a Zenderal or LoreRim game may have crashed, not this one. Then look for:

- `crash-*.log` in `Documents\My Games\Skyrim Special Edition\SKSE` (Crash Logger). If there is one of
  that minute, read it first: `arch-docs/workspace/testing-and-logs.md`.
- `%LOCALAPPDATA%\CrashDumps\SkyrimSE.exe.<pid>.dmp`. Windows writes this even when Crash Logger does not.
- The last lines of our own DLL's log, and how long before the crash they are.

## 2. Read the dump

```
py .claude/skills/crash-dump/scripts/read-dump.py --mine DragonbornsBestiary.dll
```

It prints the failing instruction, the registers, the addresses in code on that thread's stack (game
functions by Address Library id), and the threads our DLL is on.

- **Leftovers sit among the real calls.** Believe a line when the line below it is a function that
  calls it: `engine.py disasm` in the `skse-plugin` skill shows that.
- **Ours on another thread, asleep**, is its normal state. Ours in the crashing chain is a finding.
- **Our DLL missing from the chain does not clear it** if memory was damaged earlier. Ask what the
  crash needs, and whether we could have caused that.

| It says | Usually |
|---|---|
| reading a small address (`0x0`-`0x200`) | a null object; the instruction's offset says which field |
| reading `0xffffffffffffffff`, instruction `movaps` / `movdqa` | a **misaligned stack**. The top of the real chain is aligned; the first "misaligned" call going upward from the game is where it broke, usually a mod's hook |
| the same, any other instruction | a junk pointer: freed memory, or an event field nobody filled in |
| `ntdll` or an allocator | memory damaged earlier; the crash site is not the culprit |

## 3. Trace it to its cause

Find which copy of the module was loaded (the dump gives its path: a DLL can sit in `Stock game` as well as
in a mod), then its source if it is public (`gh api repos/<owner>/<repo>/contents/<path>`), at the
version that is loaded. Symbols (`.pdb`) only help if they belong to that exact build.

Worked example (2027-01-02): a crash half a second after a Bestiary popup. Failing module Engine Fixes, on the
drawing thread, `movdqa`, misaligned; our DLL asleep on two other threads. The alignment broke on
entering Engine Fixes' shadow-map patch, and its source showed the fault. Not ours.

## 4. Report

Say first whether it was our mod, then what it was, then how sure you are and what you could not
explain. Changing another mod or the user's settings is their decision: offer it once. If they
say to ignore it, leave it, and note the module and offset so that a repeat is recognised.
