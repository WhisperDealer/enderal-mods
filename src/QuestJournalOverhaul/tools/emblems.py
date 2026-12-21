"""One knotwork emblem per quest section (decided 2026-12-20), shared by 02 and 03.

QJO's knotwork movie names its frames after Skyrim's questlines; 02 sends a section HEADER to a frame
by label, and 03 points each QUEST's title knotwork at a frame by number, so each emblem carries both.
  main      the Holy Order's eye and sword (MAIN_KNOTWORK, a frame 06 adds; user 2026-12-21). Until
            then the sun, Dawnguard's frame 13, stood in for the vanilla dragon
  companion the skull: every companion comes back from death (the moon, frame 10, was tried first and
            shows a vampire's face)
  guild     QJO's own plain Factions shield
  bounty    the eye, for tracking down a mark
"""

# The main questline's knotwork (user, 2026-12-21): the Holy Order's eye and sword, a new frame after
# the faction ones. The Main header, the empty journal and every MainQuest-typed quest draw it.
MAIN_KNOTWORK = (19, "HolyOrder")

# section -> (frame number, frame label)
EMBLEMS = {
    "main": MAIN_KNOTWORK,
    "companion": (4, "DarkBrotherhood"),
    "guild": (16, "Factions"),
    "bounty": (2, "MagesGuild"),
}
PLAIN_FRAME = 8  # the plain side-quest knotwork

# Questline knotworks (user, 2026-12-21): new frames that 06 adds to knotwork_endpieces.swf after the
# 16 stock ones; 03 points a questline's quests at the frame's LABEL (the menu's gotoAndStop takes it).
# The Guilds and Companions headers keep their section emblems. Calia's is her face mark, Jespar's his
# two iron daggers. questline -> (frame number, frame label); 19 is MAIN_KNOTWORK
FACTION_KNOTWORK = {
    "golden_sickle": (17, "GoldenSickle"),
    "rhalata": (18, "Rhalata"),
    "calia": (20, "Calia"),
    "jespar": (21, "Jespar"),
}
