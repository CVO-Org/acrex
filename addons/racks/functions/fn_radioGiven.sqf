#include "..\script_component.hpp"

/*
* Author: Zorn
* The player's machine has got a radio, or not: then it is laid down where it came from. Server only.
*
* Arguments:
* 0: Handover ID <NUMBER>
* 1: The player has it <BOOL>
*
* Return Value:
* None
*
* Example:
* [1, true] call acrex_racks_fnc_radioGiven
*
* Public: No
*/

params ["_id", "_taken"];

private _index = GVAR(handovers) findIf { (_x get "id") == _id };
if (_index == -1) exitWith {};

private _handover = GVAR(handovers) deleteAt _index;
if (!_taken) then { [_handover get "radio", _handover get "pos"] call FUNC(layDown) };
