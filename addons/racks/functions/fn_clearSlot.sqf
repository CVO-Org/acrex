#include "..\script_component.hpp"

/*
* Author: Zorn
* Takes the radio out of a slot and lets its ACRE2 rack go; whoever uses the radio stops first (acrex_racks_fnc_emptyRack). Afterwards the
* radio isn't anywhere: the caller gives it to somebody, or it is gone. Server only.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Slot, from 0, with a radio mounted <NUMBER>
* 2: New radio for the slot once it is empty [class, channel], [] for none <ARRAY> (default: [])
*
* Return Value:
* None
*
* Example:
* [_box, 0] call acrex_racks_fnc_clearSlot
*
* Public: No
*/

params ["_object", "_slot", ["_next", []]];

((_object getVariable [QGVAR(slots), []]) select _slot) params ["_radio", "_rack"];

[_rack, _radio] call FUNC(emptyRack);
[_object, _slot, "", _rack, STATE_TAKING] call FUNC(setSlot);
// its own antenna again, before anybody has it. The rack stays connected
[_object] call FUNC(updateAntennas);

GVAR(nextJob) = GVAR(nextJob) + 1;
GVAR(jobs) pushBack createHashMapFromArray [
    ["id",     GVAR(nextJob)],
    ["object", _object],
    ["slot",   _slot],
    ["radio",  ""],
    ["rack",   _rack],
    ["next",   _next],
    ["step",   STEP_REMOVE],
    ["until",  CBA_missionTime + REMOVE_DELAY]
];
