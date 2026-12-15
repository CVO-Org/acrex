#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the receiver sensitivity range of a radio (CfgAcreComponents), cached per radio type.
* ACRE2 maps a signal in dBm to a quality of 0..1 between these two values.
*
* Arguments:
* 0: Radio ID <STRING>
*
* Return Value:
* [sensitivityMin, sensitivityMax] in dBm <ARRAY>
*
* Example:
* ["acre_prc152_id_1"] call acrex_relay_fnc_getSensitivity
*
* Public: No
*/

params ["_radioId"];

private _baseClass = [_radioId] call acre_sys_radio_fnc_getRadioBaseClassname;

private _cached = GVAR(sensitivity) get _baseClass;
if (!isNil "_cached") exitWith { _cached };

private _config = configFile >> "CfgAcreComponents" >> _baseClass;
private _range = [ getNumber (_config >> "sensitivityMin"), getNumber (_config >> "sensitivityMax") ];
GVAR(sensitivity) set [_baseClass, _range];

_range
