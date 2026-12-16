#include "..\script_component.hpp"

/*
* Author: Zorn
* Shows the lid of a relay case on every machine, also for players who join later. Server only, called when the lid moves. The radio in
* its slot: acrex_racks_fnc_updateLook.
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

private _open = _case getVariable [QGVAR(lidOpen), false];
private _old = _case getVariable QGVAR(shownLid);
private _first = isNil "_old";
if (!_first && { _old isEqualTo _open }) exitWith {};

_case setVariable [QGVAR(shownLid), _open];
private _jipId = format [QGVAR(look_%1), netId _case];
[QGVAR(showCase), [_case, _open], _jipId] call CBA_fnc_globalEventJIP;
if (_first) then { [_jipId, _case] call CBA_fnc_removeGlobalEventJIP };
