#include "..\script_component.hpp"


#include "initSettings.inc.sqf"
#include "initKeybinds.inc.sqf"

// language key -> abbreviation, set by missions through FUNC(setAbbreviation)
GVAR(abbreviations) = createHashMap;

// language id -> abbreviation shown in the icon
GVAR(abbreviationCache) = createHashMap;
