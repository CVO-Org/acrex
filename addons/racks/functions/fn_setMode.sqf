#include "..\script_component.hpp"

/*
* Author: Zorn
* Sets the mode of a slot. Runs on the server; called elsewhere, it is sent there. A player's request: acrex_racks_fnc_switchModeServer.
* CBA event on every machine: "acrex_racks_modeChanged" - [object, slot, mode].
*
* Arguments:
* 0: Object <OBJECT>
* 1: Slot, from 0 <NUMBER>
* 2: Mode, "operator" or "relay" <STRING>
*
* Return Value:
* Accepted <BOOL>
*
* Example:
* [_box, 0, "relay"] call acrex_racks_fnc_setMode
*
* Public: Yes
*/

params [["_object", objNull, [objNull]], ["_slot", 0, [0]], ["_mode", MODE_OPERATOR, [""]]];

if !(isServer) exitWith {
    [QGVAR(setMode), [_object, _slot, _mode]] call CBA_fnc_serverEvent;
    true
};

private _modes = +(_object getVariable [QGVAR(modes), []]);
if (_slot < 0 || { _slot >= count _modes } || { !(_mode in ([_object] call FUNC(getModes))) }) exitWith { false };
if ((_modes select _slot) isEqualTo _mode) exitWith { true };

_modes set [_slot, _mode];
_object setVariable [QGVAR(modes), _modes, true];
// nobody talks over a radio in Relay Mode
[_object] call FUNC(updateAccess);
[QGVAR(modeChanged), [_object, _slot, _mode]] call CBA_fnc_globalEvent;

true
