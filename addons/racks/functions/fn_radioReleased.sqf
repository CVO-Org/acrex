#include "..\script_component.hpp"

/*
* Author: Zorn
* The player's machine has taken a radio out of the inventory, or not. From here on it belongs to the server. When the
* server has given up waiting in the meantime, the radio goes back. Server only.
*
* Arguments:
* 0: Job ID <NUMBER>
* 1: Radio is out of the inventory <BOOL>
* 2: Unit <OBJECT>
* 3: Radio ID <STRING>
* 4: Object <OBJECT>
*
* Return Value:
* None
*
* Example:
* [1, true, player, "acre_prc152_id_1", _box] call acrex_racks_fnc_radioReleased
*
* Public: No
*/

params ["_id", "_released", "_unit", "_radio", "_object"];

private _index = GVAR(jobs) findIf { (_x get "id") == _id && { (_x get "step") == STEP_RELEASE } && { !(_x getOrDefault ["done", false]) } };

if (_index == -1) exitWith {
    // in the rack after all: the server has seen that the inventory was without it
    if (!_released || { _radio in ([_object] call FUNC(getRadios)) }) exitWith {};
    INFO_2("radio %1 came too late, back to %2",_radio,_unit);
    [_radio, _unit, _object] call FUNC(addHandover);
};

private _job = GVAR(jobs) select _index;
if (_released) then {
    _job set ["released", true];
} else {
    [_job, LSTRING(mountFailed)] call FUNC(cancelJob);
};
