#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the modes a housing can have (config acrex_racks_modes), the one it starts with first.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* Modes <ARRAY of STRING>
*
* Example:
* [_box] call acrex_racks_fnc_getModes
*
* Public: No
*/

params ["_object"];

private _modes = getArray (configOf _object >> QGVAR(modes)) select { _x in [MODE_OPERATOR, MODE_RELAY] };
[_modes, [MODE_OPERATOR, MODE_RELAY]] select (_modes isEqualTo [])
