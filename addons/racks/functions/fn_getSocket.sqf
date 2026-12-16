#include "..\script_component.hpp"

/*
* Author: Zorn
* Where the cable of the external antenna is plugged into a housing: a memory point of its model, named in the config. With several sizes one
* point per number of slots (acrex_racks_cablePoints), else acrex_racks_cablePoint.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* Position in the model <ARRAY>
*
* Example:
* [_box] call acrex_racks_fnc_getSocket
*
* Public: No
*/

params ["_object"];

private _config = configOf _object;
private _point = getText (_config >> QGVAR(cablePoint));
if (_point isEqualTo "") then { _point = CABLE_POINT };
private _points = getArray (_config >> QGVAR(cablePoints));
_point = _points param [(count (_object getVariable [QGVAR(slots), []])) - 1, _point];

_object selectionPosition [_point, "Memory"]
