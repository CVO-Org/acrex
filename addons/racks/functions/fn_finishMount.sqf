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

// a dedicated server can't set a channel
private _channel = _job get "channel";
private _hasChannels = getNumber (configFile >> QGVAR(radios) >> ([_radio] call FUNC(getRadioClass)) >> "hasChannels") == 1;
if (_channel > 0 && { _hasChannels }) then {
    private _players = ([] call CBA_fnc_players) select RACKS_READY;
    if (_players isEqualTo []) exitWith { WARNING_2("no player there to set radio %1 to channel %2",_radio,_channel) };
    [QGVAR(setChannel), [_radio, _channel], _players select 0] call CBA_fnc_targetEvent;
};
