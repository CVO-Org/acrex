#include "..\script_component.hpp"

/*
* Author: Zorn
* Gives the known towers their connector boxes, at mission start. Server only.
*
* Arguments:
* 0: BOXES_ALL (0), BOXES_PLACED (1) or BOXES_NONE (2) <NUMBER>
*
* Return Value:
* None
*
* Example:
* [0] call acrex_relay_towers_fnc_placeBoxes
*
* Public: No
*/

params ["_which"];

if (!isServer || { _which == BOXES_NONE }) exitWith {};

private _start = diag_tickTime;
private _towers = [_which == BOXES_ALL] call FUNC(findTowers);
private _found = diag_tickTime;
{ [_x] call FUNC(addBox) } forEach _towers;
INFO_3("%1 towers found in %2 ms, boxes placed in %3 ms",count _towers,(1000 * (_found - _start)) toFixed 1,(1000 * (diag_tickTime - _found)) toFixed 1);
