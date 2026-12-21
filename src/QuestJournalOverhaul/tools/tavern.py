"""The Tavern Games stats category (used by 01, the journal's StatsPage).

Decided 2026-12-21: Enderal's two tavern games get a General Stats category of their own instead of
sitting at one end of General. Enderal adds their rows itself, from Papyrus, on every journal open:
_SAG_PC_StatsTrack_PlayerScript ("Battle for Treomar", the card game) and _sag_activ_newstatsscripts
(Morala's Dice) call StatsPage.PopulateStatsList(name, value, "0", "") with the names below. Whether
those rows came before or after the stock General rows depended on whether the engine's own
updateStats had run first, i.e. on which page the journal opened.

Each name is a translation key ("$" + name) in Enderal's own translate_<language>.txt (all 11), whose
text reads "<Tavern Games> - <game>: <stat>" (Chinese writes "-" with no spaces). The patched
PopulateStatsList files these names under the new category in the order below, translating each key
through a hidden text field and keeping only the part after the prefix; the category's own title is
that prefix, read the same way off the first name.

Not done with translation files of our own: SKSE reads Interface\\Translations\\<name>_<LANGUAGE>.txt
only for ENABLED PLUGINS (skse64 Translation.cpp walks plugins.txt) and this conversion ships none, so
a file of ours drew its raw $keys in game; and writing the keys into the engine's translator from the
DLL crashed at startup on Basenderal (2026-12-21), where another plugin had replaced the translator.
"""

STATS = (
    "Card Game: won games",
    "Card Game: lost games",
    "Card Game: ex aequo",
    "Card Game: total games played",
    "Card Game: total won gold",
    "Card Game: total lost gold",
    "Card Game: victory ratio",
    "Card Game: last opponent",
    "Tavern Games - Dice Jack: won games",
    "Tavern Games - Dice Jack: lost games",
    "Tavern Games - Dice Jack: ex aequo",
    "Tavern Games - Dice Jack: won gold",
    "Tavern Games - Dice Jack: lost gold",
    "Tavern Games - Dice Jack: victory ratio",
)
FALLBACK_TITLE = "Tavern Games"  # only if the translated text carries no prefix
