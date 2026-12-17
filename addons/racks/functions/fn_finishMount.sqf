#include "..\script_component.hpp"

/*
* Author: Zorn
* Last step of mounting: the radio goes into its rack, the slot is ready. Server only.
*
* Arguments:
* 0: Job (acrex_racks_fnc_addJob) <HASHMAP>
*
* Return Value:
* None
*
* Example:
* [_job] call acrex_racks_fnc_finishMount
*
* Public: No
*/

params ["_job"];

private _object = _job get "object";
private _radio = _job get "radio";
private _rack = _job get "rack";

// ACRE2 has mounted a new radio itself
if !(_job get "new") then {
    // as ACRE2's sys_rack fnc_mountRadio, without a player
    [_rack, "setState", ["mountedRadio", _radio]] call acre_sys_data_fnc_dataEvent;
    [_rack, "mountRadio", _radio] call acre_sys_data_fnc_dataEvent;
};

[_object, _job get "slot", _radio, _rack, STATE_MOUNTED] call FUNC(setSlot);
_job set ["done", true];
[_object] call FUNC(updateAntennas);

[_radio, _job get "channel"] call FUNC(sendChannel);
