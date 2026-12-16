#include "..\script_component.hpp"

/*
* Author: Zorn
* How far (metres) the antenna of a Radio Station Rack can be away: config acrex_racks_reach of the housing, 10 m without one.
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

private _reach = getNumber (configOf _object >> QGVAR(reach));
[DEFAULT_REACH, _reach] select (_reach > 0)
