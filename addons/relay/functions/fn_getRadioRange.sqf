#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the frequency range a relay forwards over a radio, from the config list acrex_relay_radios.
* A radio that isn't listed has no limit. Cached per radio class.
*
* Arguments:
* 0: Radio ID <STRING>
*
* Return Value:
* [lowest, highest frequency in MHz], [] when a relay can't use this radio (canRelay = 0) <ARRAY>
*
* Example:
* ["acre_prc117f_id_1"] call acrex_relay_fnc_getRadioRange
*
* Public: No
*/

params ["_radioId"];

private _baseClass = [_radioId] call acre_sys_radio_fnc_getRadioBaseClassname;

private _cached = GVAR(radioRange) get _baseClass;
if (!isNil "_cached") exitWith { _cached };

private _config = configFile >> QGVAR(radios) >> _baseClass;
private _range = switch (true) do {
    case (!isClass _config): { [0, FREQUENCY_ANY] };
    case (getNumber (_config >> "canRelay") == 0): { [] };
    default { [getNumber (_config >> "frequencyMin"), getNumber (_config >> "frequencyMax")] };
};
GVAR(radioRange) set [_baseClass, _range];

_range
