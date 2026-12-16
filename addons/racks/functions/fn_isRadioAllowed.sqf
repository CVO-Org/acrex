#include "..\script_component.hpp"

/*
* Author: Zorn
* Whether a Radio Station Rack takes a kind of radio: ACRE2 has a rack for it, and this one isn't limited to others.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Radio ID or radio class <STRING>
*
* Return Value:
* Allowed <BOOL>
*
* Example:
* [_box, "ACRE_PRC152"] call acrex_racks_fnc_isRadioAllowed
*
* Public: No
*/

params ["_object", "_radio"];

private _class = [_radio] call FUNC(getRadioClass);
if (_class isEqualTo "") exitWith { false };

private _allowed = _object getVariable [QGVAR(allowedRadios), []];
_allowed isEqualTo [] || { _allowed findIf { _x == _class } != -1 }
