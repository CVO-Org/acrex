#include "..\script_component.hpp"

/*
* Author: Zorn
* Shows a housing with as many slots as its rack has, if it has several sizes (config acrex_racks_showSize). Server only: the function named there has to reach all players.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_cabinet] call acrex_racks_fnc_showSize
*
* Public: No
*/

params ["_object"];

private _show = getText (configOf _object >> QGVAR(showSize));
if (!isServer || { _show isEqualTo "" }) exitWith {};
[_object, count (_object getVariable [QGVAR(slots), []])] call (missionNamespace getVariable [_show, {}]);
