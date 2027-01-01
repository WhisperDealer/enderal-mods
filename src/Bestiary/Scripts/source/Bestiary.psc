Scriptname Bestiary Hidden

;Unlocks a bestiary entry by name, returns False if the name isn't recognized
;use the bestiary keywords of the creature minus the "Bestiary" prefix
;e.g. Bestiary.UnlockEntry("bear"), Bestiary.UnlockEntry("ice wolf")
bool Function UnlockEntry(string creatureName) global native

;Opens the bestiary menu
Function Open() global native

;Blocks the bestiary menu from being opened if set to False
;Blocked state remains persistent in a save until reverted with this same function
Function SetBlocked(bool block) global native

;Returns True if the bestiary menu is currently blocked, else False
bool Function IsBlocked() global native