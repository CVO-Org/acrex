#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the radio of a Radio Station Rack that a ground spike belongs to: the connected one, without a connection the first
* mounted one that can be connected (config acrex_racks_radios, groundSpike).
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* Radio ID, "" without one <STRING>
*
* Example:
* [_box] call acrex_racks_fnc_getConnectRadio
*
* Public: No
*/

params [["_object", objNull, [objNull]]];

private _radios = [_object] call FUNC(getRadios);
private _connected = _object getVariable [QGVAR(connectedRadio), ""];
if (_connected isNotEqualTo "" && { _connected in _radios }) exitWith { _connected };

_radios param [_radios findIf { getNumber (configFile >> QGVAR(radios) >> ([_x] call FUNC(getRadioClass)) >> "groundSpike") == 1 }, ""]
