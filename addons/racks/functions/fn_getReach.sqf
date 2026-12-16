#include "..\script_component.hpp"

/*
* Author: Zorn
* How far (metres) the antenna of a Radio Station Rack can be away: what it was set up with (acrex_racks_fnc_initRack), else config
* acrex_racks_reach of the housing, else 10 m. The same on every machine.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* Metres <NUMBER>
*
* Example:
* [_box] call acrex_racks_fnc_getReach
*
* Public: No
*/

params ["_object"];

private _reach = _object getVariable [QGVAR(reach), 0];
if (_reach <= 0) then { _reach = getNumber (configOf _object >> QGVAR(reach)) };
[DEFAULT_REACH, _reach] select (_reach > 0)
