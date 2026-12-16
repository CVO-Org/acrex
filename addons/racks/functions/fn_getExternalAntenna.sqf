#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the external antenna a Radio Station Rack is connected to. The same on every machine, also without a radio in it.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* Antenna, objNull without one or when it is destroyed <OBJECT>
*
* Example:
* [_box] call acrex_racks_fnc_getExternalAntenna
*
* Public: Yes
*/

params [["_object", objNull, [objNull]]];

private _antenna = _object getVariable [QGVAR(externalAntenna), objNull];
[objNull, _antenna] select (alive _antenna)
