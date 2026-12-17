#include "..\script_component.hpp"

/*
* Author: Zorn
* Sets a new radio to its channel at mission start. Runs on one player's machine, as soon as that knows the radio.
*
* Arguments:
* 0: Radio ID <STRING>
* 1: Channel <NUMBER>
*
* Return Value:
* None
*
* Example:
* ["acre_prc152_id_1", 3] call acrex_racks_fnc_setChannel
*
* Public: No
*/

params ["_radio", "_channel"];

[{
    params ["_radio"];
    [_radio] call acre_sys_data_fnc_isRadioInitialized && { !isNil { [_radio, "getState", "channels"] call acre_sys_data_fnc_dataEvent } }
}, {
    params ["_radio", "_channel"];
    // ACRE2 limits the channel too, but the AN/PRC-148 then shows another group than the one it is on
    private _last = count ([_radio, "getState", "channels"] call acre_sys_data_fnc_dataEvent);
    if (_channel > _last) then { WARNING_3("radio %1 has no channel %2, using its last one %3",_radio,_channel,_last) };
    [_radio, _channel min _last] call acre_api_fnc_setRadioChannel;
}, _this, TIMEOUT_ID, {
    WARNING_2("radio %1 not ready, channel %2 not set",_this select 0,_this select 1);
}] call CBA_fnc_waitUntilAndExecute;
