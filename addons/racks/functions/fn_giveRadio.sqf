#include "..\script_component.hpp"

/*
* Author: Zorn
* The unit gets a radio from a rack, on the ground at their feet when there is no room any more. Runs on the machine of the
* player and reports to the server. A dead unit doesn't get it.
*
* Arguments:
* 0: Unit <OBJECT>
* 1: Radio ID <STRING>
* 2: Handover ID <NUMBER>
*
* Return Value:
* None
*
* Example:
* [player, "acre_prc152_id_1", 1] call acrex_racks_fnc_giveRadio
*
* Public: No
*/

params ["_unit", "_radio", "_id"];

private _taken = alive _unit && { local _unit };
if (_taken) then {
    if (_unit canAdd _radio) exitWith { _unit addItem _radio };
    [_radio, getPosASL _unit] call FUNC(layDown);
    [localize LSTRING(radioOnGround)] call CBA_fnc_notify;
};

[QGVAR(radioGiven), [_id, _taken]] call CBA_fnc_serverEvent;
