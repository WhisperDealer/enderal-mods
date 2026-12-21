"""One knotwork emblem per quest section (decided 2026-12-20), shared by 02 and 03.

QJO's knotwork movie names its frames after Skyrim's questlines; 02 sends a section HEADER to a frame
by label, and 03 points each QUEST's title knotwork at a frame by number, so each emblem carries both.
  main      the sun (Dawnguard's frame), standing in for the vanilla dragon: the Holy Order, the Sun
            Temple, the Sunfire
  companion the skull: every companion comes back from death (the moon, frame 10, was tried first and
            shows a vampire's face)
  guild     QJO's own plain Factions shield
  bounty    the eye, for tracking down a mark
"""

# section -> (frame number, frame label)
EMBLEMS = {
    "main": (13, "DLC01Dawnguard"),
    "companion": (4, "DarkBrotherhood"),
    "guild": (16, "Factions"),
    "bounty": (2, "MagesGuild"),
}
PLAIN_FRAME = 8  # the plain side-quest knotwork

# Faction knotworks (user, 2026-12-21): new frames that 06 adds to knotwork_endpieces.swf after the
# 16 stock ones; 03 points a faction's quests at the frame's LABEL (the menu's gotoAndStop takes it).
# The Guilds header keeps the plain shield. faction -> (frame number, frame label)
FACTION_KNOTWORK = {
    "golden_sickle": (17, "GoldenSickle"),
    "rhalata": (18, "Rhalata"),
}
