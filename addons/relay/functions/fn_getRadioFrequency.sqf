#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the frequency a radio transmits on. Looked up again every FREQUENCY_CACHE_TIME seconds.
*
* Arguments:
* 0: Radio ID <STRING>
*
* Return Value:
* Frequency in MHz, -1 when ACRE2 doesn't know one <NUMBER>
*
* Example:
* ["acre_prc117f_id_1"] call acrex_relay_fnc_getRadioFrequency
*
* Public: No
*/

params ["_radioId"];

(GVAR(frequencyCache) getOrDefault [_radioId, [-1e6, -1]]) params ["_time", "_frequency"];
if (diag_tickTime - _time < FREQUENCY_CACHE_TIME) exitWith { _frequency };

private _channel = [_radioId, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent;
_frequency = if (isNil "_channel") then { -1 } else { _channel getVariable ["frequencyTX", -1] };
GVAR(frequencyCache) set [_radioId, [diag_tickTime, _frequency]];

_frequency
