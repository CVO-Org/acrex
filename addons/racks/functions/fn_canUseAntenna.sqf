#include "..\script_component.hpp"

/*
* Author: Zorn
* Whether a kind of radio can use an external antenna (config acrex_racks_antennas, radios).
*
* Arguments:
* 0: Radio ID or class <STRING>
* 1: Antenna <OBJECT>
*
* Return Value:
* Can use it <BOOL>
*
* Example:
* ["acre_prc152_id_1", _groundSpike] call acrex_racks_fnc_canUseAntenna
*
* Public: No
*/

params ["_radio", "_antenna"];

private _radios = getArray (configFile >> QGVAR(antennas) >> typeOf _antenna >> "radios");
private _class = [_radio] call FUNC(getRadioClass);
_class isNotEqualTo "" && { _radios isEqualTo [] || { _class in _radios } }
