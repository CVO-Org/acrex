#include "..\script_component.hpp"

/*
* Author: Zorn
* The player of this machine stops using a rack radio that is about to leave its rack. Runs on every machine, before the rack is emptied
* (acrex_racks_fnc_emptyRack). ACRE2 notices by itself only up to a second later. Until then it looks for the rack of a radio that is in
* none any more, and logs a script error when it wants to show the radio's name (sys_rack fnc_getRackBaseClassname, rack "").
*
* Arguments:
* 0: Object with the rack <OBJECT>
* 1: Radio ID <STRING>
*
* Return Value:
* None
*
* Example:
* [_box, "acre_prc152_id_1"] call acrex_racks_fnc_endUse
*
* Public: No
*/

params ["_object", "_radio"];

if (!hasInterface || { isNil "ACRE_ACCESSIBLE_RACK_RADIOS" } || { isNil "ACRE_HEARABLE_RACK_RADIOS" }) exitWith {};

// as ACRE2 has written it
private _used = (ACRE_ACCESSIBLE_RACK_RADIOS + ACRE_HEARABLE_RACK_RADIOS) select { _x == _radio };
{ [_object, acre_player, _x] call acre_sys_rack_fnc_stopUsingMountedRadio } forEach _used;

// ACRE2 takes the next radio of the player, and there may be none
if (isNil "ACRE_ACTIVE_RADIO") then { ACRE_ACTIVE_RADIO = "" };
