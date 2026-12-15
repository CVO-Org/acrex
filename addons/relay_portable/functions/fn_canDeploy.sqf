#include "..\script_component.hpp"

/*
* Author: Zorn
* Whether a unit can set a relay case up here: on foot, on land, carrying a relay case.
*
* Arguments:
* 0: Unit <OBJECT>
* 1: Case item class, "" for any <STRING> (default: "")
*
* Return Value:
* Can deploy <BOOL>
*
* Example:
* [player] call acrex_relay_portable_fnc_canDeploy
*
* Public: No
*/

params [["_unit", objNull, [objNull]], ["_item", "", [""]]];

if (!alive _unit || { !isNull objectParent _unit }) exitWith { false };
if (surfaceIsWater (getPosASL _unit) || { ((getPosASLW _unit) select 2) < 0 }) exitWith { false };

private _items = items _unit;
if (_item isNotEqualTo "") exitWith { _item in _items };
_items findIf { isText (configFile >> "CfgWeapons" >> _x >> QGVAR(deployed)) } != -1
