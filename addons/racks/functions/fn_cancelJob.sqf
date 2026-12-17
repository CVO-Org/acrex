#include "..\script_component.hpp"

/*
* Author: Zorn
* A radio can't be mounted: the slot is free again, the player gets a message. A radio that belongs to the server already
* goes back to the player. A new radio is tried again, START_TRIES times. Server only.
*
* Arguments:
* 0: Job (acrex_racks_fnc_addJob) <HASHMAP>
* 1: Message for the player, a stringtable key <STRING>
*
* Return Value:
* None
*
* Example:
* [_job, "STR_acrex_racks_mountFailed"] call acrex_racks_fnc_cancelJob
*
* Public: No
*/

params ["_job", "_message"];

private _object = _job get "object";
private _rack = _job get "rack";
private _radio = _job get "radio";
private _unit = _job get "unit";
private _tries = _job get "tries";

WARNING_4("%1: radio %2 not mounted, step %3, try %4",_object,_radio,_job get "step",_tries);

if (_rack isNotEqualTo "") then { [_object, _rack] call FUNC(removeRack) };

if ((_job get "new") && { _tries < START_TRIES }) exitWith {
    _job set ["rack", ""];
    _job set ["step", STEP_WAIT];
    _job set ["tries", _tries + 1];
    [_object, _job get "slot", _radio, "", STATE_MOUNTING] call FUNC(setSlot);
};

[_object, _job get "slot", "", "", STATE_EMPTY] call FUNC(setSlot);
_job set ["done", true];

if (_job get "released") then { [_radio, _unit, _object] call FUNC(addHandover) };
if (!isNull _unit) then { [QGVAR(notify), [_message], _unit] call CBA_fnc_targetEvent };
