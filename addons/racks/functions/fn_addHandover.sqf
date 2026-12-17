#include "..\script_component.hpp"

/*
* Author: Zorn
* Gives a radio that belongs to the server to a unit. Until the player's machine confirms it, the server keeps watch
* (acrex_racks_fnc_runHandovers): when the player is gone, the radio is laid down at the object. Server only.
*
* Arguments:
* 0: Radio ID <STRING>
* 1: Unit <OBJECT>
* 2: Object it comes from <OBJECT>
*
* Return Value:
* None
*
* Example:
* ["acre_prc152_id_1", player, _box] call acrex_racks_fnc_addHandover
*
* Public: No
*/

params ["_radio", "_unit", "_object"];

GVAR(nextJob) = GVAR(nextJob) + 1;
private _id = GVAR(nextJob);
GVAR(handovers) pushBack createHashMapFromArray [
    ["id",     _id],
    ["radio",  _radio],
    ["unit",   _unit],
    ["remote", !local _unit],
    // the object can be gone by then
    ["pos",    [_object] call FUNC(getGroundPos)]
];

if (!isNull _unit) then { [QGVAR(giveRadio), [_unit, _radio, _id], _unit] call CBA_fnc_targetEvent };
