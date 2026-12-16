#include "..\script_component.hpp"

/*
* Author: Zorn
* Shows the mount and the radio of a relay case and its lid on every machine, also for players who join later. Server only,
* called when the lid moves and when its slot has changed (event acrex_racks_slotChanged).
*
* Arguments:
* 0: Relay case <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_case] call acrex_relay_portable_fnc_updateCase
*
* Public: No
*/

params ["_case"];

if (!isServer || { isNull _case }) exitWith {};

private _class = [([_case] call EFUNC(racks,getRadios)) param [0, ""]] call EFUNC(racks,getRadioClass);
private _look = [[_class] call FUNC(getMount), _case getVariable [QGVAR(lidOpen), false]];
if (_look isEqualTo (_case getVariable [QGVAR(look), []])) exitWith {};

private _jipId = format [QGVAR(look_%1), netId _case];
private _first = isNil { _case getVariable QGVAR(look) };
_case setVariable [QGVAR(look), _look];
[QGVAR(showCase), [_case] + _look, _jipId] call CBA_fnc_globalEventJIP;
if (_first) then { [_jipId, _case] call CBA_fnc_removeGlobalEventJIP };
