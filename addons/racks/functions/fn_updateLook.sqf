#include "..\script_component.hpp"

/*
* Author: Zorn
* Shows the radios in the slots of a Radio Station Rack on every machine, also for players who join later. How: the function its config
* names, acrex_racks_showRadio; a rack without one, e.g. a plain box, shows nothing. Server only, called when a slot has changed.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_station] call acrex_racks_fnc_updateLook
*
* Public: No
*/

params ["_object"];

if (!isServer || { isNull _object } || { getText (configOf _object >> QGVAR(showRadio)) isEqualTo "" }) exitWith {};

private _look = ([_object] call FUNC(getRadios)) apply { [_x] call FUNC(getRadioClass) };
private _old = _object getVariable QGVAR(look);
private _first = isNil "_old";
if (!_first && { _old isEqualTo _look }) exitWith {};

_object setVariable [QGVAR(look), _look];
private _jipId = format [QGVAR(look_%1), netId _object];
[QGVAR(showRadios), [_object, _look], _jipId] call CBA_fnc_globalEventJIP;
if (_first) then { [_jipId, _object] call CBA_fnc_removeGlobalEventJIP };
