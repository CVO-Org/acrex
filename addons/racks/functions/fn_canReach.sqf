#include "..\script_component.hpp"

/*
* Author: Zorn
* Whether a unit can change something at a Radio Station Rack: on foot, close to it, and the rack is open.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Unit <OBJECT>
* 2: Distance in metres <NUMBER> (default: 10)
*
* Return Value:
* Can reach it <BOOL>
*
* Example:
* [_box, player] call acrex_racks_fnc_canReach
*
* Public: No
*/

params ["_object", "_unit", ["_distance", REACH]];

alive _object && { alive _unit } && { isNull objectParent _unit } && { _object getVariable [QGVAR(open), true] } && { _unit distance _object <= _distance }
