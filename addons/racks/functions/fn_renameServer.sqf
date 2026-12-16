#include "..\script_component.hpp"

/*
* Author: Zorn
* Accepts or refuses a player's request for another station name. Server only.
*
* Arguments:
* 0: Unit <OBJECT>
* 1: Object <OBJECT>
* 2: Name <STRING>
*
* Return Value:
* Accepted <BOOL>
*
* Example:
* [player, _box, "Tower North"] call acrex_racks_fnc_renameServer
*
* Public: No
*/

params [["_unit", objNull, [objNull]], ["_object", objNull, [objNull]], ["_name", "", [""]]];

if (!isServer || { isNull _unit }) exitWith { false };

if !([_object, _unit, REACH_SERVER] call FUNC(canReach)) exitWith {
    [QGVAR(notify), [LSTRING(outOfReach)], _unit] call CBA_fnc_targetEvent;
    false
};

[_object, _name] call FUNC(setName);
true
