#include "..\script_component.hpp"

/*
* Author: Zorn
* Whether a Radio Station Rack takes a kind of radio: ACRE2 has a rack for it, this one isn't limited to others, and the CBA
* setting for this kind is on. The setting only counts for what players mount: not for radios at mission start, and a radio that
* is in a rack already stays there.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Radio ID or class <STRING>
* 2: Also ask the CBA setting <BOOL> (default: true)
*
* Return Value:
* Allowed <BOOL>
*
* Example:
* [_box, "acre_prc152_id_1"] call acrex_racks_fnc_isRadioAllowed
*
* Public: No
*/

params ["_object", "_radio", ["_setting", true]];

private _class = [_radio] call FUNC(getRadioClass);
if (_class isEqualTo "") exitWith { false };
if (_setting && { !(missionNamespace getVariable [format [QSET(allow_%1), _class], true]) }) exitWith { false };

private _allowed = _object getVariable [QGVAR(allowedRadios), []];
_allowed isEqualTo [] || { _allowed findIf { _x == _class } != -1 }
