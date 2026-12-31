"""One knotwork emblem per quest section (decided 2026-12-20), shared by 02 and 03.

QJO's knotwork movie names its frames after Skyrim's questlines; 02 sends a section HEADER to a frame
by label, and 03 points each QUEST's title knotwork at a frame by number, so each emblem carries both.
  main      the Holy Order's eye and sword (MAIN_KNOTWORK, a frame 06 adds; user 2026-12-21). Until
            then the sun, Dawnguard's frame 13, stood in for the vanilla dragon
  companion two ravens face to face, the gap between them a heart (COMPANION_KNOTWORK, a frame 06 adds;
            user 2026-12-22): two bound together, naming no companion, so a modded one fits under it too. Only
            the Companions header draws it: every companion quest has its own piece (Calia's mark,
            Jespar's daggers, the Rhalata piece for Brothers). Until then the skull, frame 4 (every
            companion comes back from death; the moon, frame 10, was tried first and shows a vampire's face)
  guild     a hanging swallowtail guild banner (GUILD_KNOTWORK, a frame 06
            adds; user 2026-12-21). Only the Guilds header draws it: every guild quest has its
            questline's own knotwork. Until then QJO's plain Factions shield, frame 16
  bounty    no longer a section (user, 2026-12-22: the bounty quests sit in Side Quests). The three
            bounty quests still draw a coin purse with a dagger stabbed through it (BOUNTY_KNOTWORK, a
            frame 06 adds; user 2026-12-21): the reward and the kill. Until then QJO's eye, frame 2
  completed / failed  an hourglass, whole and shattered (COMPLETED_KNOTWORK, FAILED_KNOTWORK, frames 06
            adds; user 2026-12-21), on the two headers only. Until then the stock 14 and 15
  side      the Enderal logo (SIDE_KNOTWORK, a frame 06 adds; user 2026-12-21). Until then the plain
            frame 8
"""

# The main questline's knotwork (user, 2026-12-21): the Holy Order's eye and sword, a new frame after
# the faction ones. The Main header draws it; the quests and the empty journal draw MAIN_QUEST_KNOTWORK.
MAIN_KNOTWORK = (19, "HolyOrder")

# The Guilds header (user, 2026-12-21): a hanging swallowtail guild banner, as Skyrim's Factions frame
# was, bearing a ring and dot (the orbit glyph of Forgotten Stories' MysticRune.png); the cloth's colours
# are flipped from the generated art (solid banner, the ring and border in the paper colour). Nothing names a
# faction, so any (a modder's included) sits under it. A wax seal on a charter was tried first and dropped. Reworked the same day: the banner drawn ~1.3x and moved in line
# with the Holy Order eye, a long ribbon streamer unfurling from its pole to the left. On 2026-12-22 the knot on
# its right became ribbon too: the left streamer's first fold mirrored, running into the bracket.
# Since 2026-12-29 that side starts as the other headers' knot at the bracket and its cords merge into the ribbon
# (concept 1 of 4, over versions keeping Main's hanging loop): all ribbon did not match the other headers.
# A frame 06 adds after the side and misc ones.
GUILD_KNOTWORK = (24, "Guilds")

# The bounty quests (user, 2026-12-21; their own section until 2026-12-22): a tied coin purse stabbed through by a dagger.
# A noticeboard (where Enderal hands out bounties, `_00E_NQ_Bounty01_Board`) was tried first and stood
# too tall over the knotwork. Reworked 2026-12-22 (concept 2 of 4) as a compact piece: the cords tie the purse's neck
# and cross over purse and blade, a short trail to the left, no coins. A frame 06 adds after Guilds.
BOUNTY_KNOTWORK = (25, "Bounty")

# Completed and Failed headers (user, 2026-12-21): an hourglass, the Cycle's time running out. Completed draws
# it whole, Failed cracked open with its sand spilling out (generated as an edit of the whole one, so the
# two pieces share one knot), the emblem drawn 1.3x the generated size (1.5x stood too tall). Only the two headers draw them; each finished quest keeps its own section's
# knotwork. Until then QJO's stock Completed and Failed frames, 14 and 15. Frames 06 adds after Bounty.
# Reworked the same day (concept 4, then the clean-snap edit): the knot replaced by streams of sand on both
# sides and the hourglass moved in line with the Holy Order eye; on Failed the right stream runs as on
# Completed and the left one is a third as long and snaps off abruptly.
COMPLETED_KNOTWORK = (26, "Hourglass")
FAILED_KNOTWORK = (27, "HourglassBroken")

# Since 2026-12-29 the right wing's feathers run into knotwork at the bracket, like the other headers (concept 2 of 4);
# only the art right of the right-hand raven is new.
# Companions header (user, 2026-12-22): two ravens face to face, the white between them a heart, their wings the
# ornament on both sides (raven concept 2 of 4, over a split mask and a heart in thorns). The generated bracket was
# replaced by the hourglass piece's, which puts the beaks on the Holy Order eye's line, and the right wing's tips
# narrowed to end inside it. Until then two clasped forearms (2026-12-21), with boot prints and then a twisted cord
# to their left, both dropped. A frame 06 adds after the hourglasses.
COMPANION_KNOTWORK = (28, "Fellowship")

# The main and side QUESTS' own pieces (user, 2026-12-23): the headers' emblems redrawn compact like the
# questline ones (centre 3.68 bracket heights from the right edge), because the wide header pieces stood out
# as quest titles. Main: the cords wrap the eye and sword and turn into the header's flames on the left
# (flame edit 4 of concept 1); its right side is the header's irregular knot, shortened (option 1 of 8, the same day:
# an even plait looked "too normal and symmetrical"). Side: a cord wraps the crumbling orb (concept 2 of 4). The headers, and only
# they, keep MAIN_KNOTWORK and SIDE_KNOTWORK. Frames 06 adds last.
MAIN_QUEST_KNOTWORK = (30, "HolyOrderQuest")
SIDE_QUEST_KNOTWORK = (31, "EnderalQuest")

# section -> (frame number, frame label)
EMBLEMS = {
    "main": MAIN_KNOTWORK,
    "companion": COMPANION_KNOTWORK,
    "guild": GUILD_KNOTWORK,
}
# Jelidity's Knotwork IDs of the quests' own pieces, from 37 on, in the order Enderal Knotworks' INI uses
# (knotworks.py there checks it). Used by the pages that let Knotwork choose the piece (questpage.py).
KNOTWORK_FIRST_ID = 37
KNOTWORK_LABELS = ["HolyOrderQuest", "EnderalQuest", "GoldenSickle", "Rhalata", "Calia", "Jespar", "Bounty", "EnderalMisc",
                   "DustPit"]

PLAIN_FRAME = 8  # the plain side-quest knotwork

# Side and misc knotworks (user, 2026-12-21), frames 06 adds after the questline ones. SIDE_KNOTWORK: the
# Enderal logo (the torn arc over the cracked, crumbling orb), on the
# Side Quests header (it replaces the plain frame 8 there; the quests draw SIDE_QUEST_KNOTWORK). MISC_KNOTWORK: the
# open book, knotwork running into it and its pages blowing away (2026-12-22; the logo cut off through
# the orb until then), on the Misc Objectives screen and the four collection quests (category
# "misc"), which show as quests once finished or with no objective open.
SIDE_KNOTWORK = (22, "Enderal")
MISC_KNOTWORK = (23, "EnderalMisc")

# Questline knotworks (user, 2026-12-21): new frames that 06 adds to knotwork_endpieces.swf after the
# 16 stock ones; 03 points a questline's quests at the frame's LABEL (the menu's gotoAndStop takes it).
# The Guilds and Companions headers keep their section emblems. Calia's is her face mark, Jespar's his
# two iron daggers. All four were reworked on 2026-12-22 as compact pieces, with Bounty: a larger emblem bound by the
# cords near the bracket, its centre 3.68 bracket heights from the right edge, and a small left side. questline -> (frame number, frame label); 19 is MAIN_KNOTWORK
FACTION_KNOTWORK = {
    "golden_sickle": (17, "GoldenSickle"),
    "rhalata": (18, "Rhalata"),
    "calia": (20, "Calia"),
    "jespar": (21, "Jespar"),
    # Blood and Dust (FS_NQR01) alone (user, 2026-12-23): the barred gate of the Dust Pit, dust rolling out
    # under it (gate concept 3 of 4, its trail shortened). The quest is illegal pit fights until its last
    # entries name the Rhalata, so their eye would give them away; it starts with the second quest.
    "dust_pit": (29, "DustPit"),
}
