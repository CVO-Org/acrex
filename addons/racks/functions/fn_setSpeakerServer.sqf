#include "..\script_component.hpp"

/*
* Author: Zorn
* A player switches the built-in speaker or sets its volume: beside an open rack only. Server only.
*
* Arguments:
* 0: Unit of the player <OBJECT>
* 1: Object <OBJECT>
* 2: Slot, from 0 <NUMBER>
* 3: On <BOOL>, or volume <NUMBER>
*
* Return Value:
* Accepted <BOOL>
*
* Example:
* [player, _case, 0, 0.8] call acrex_racks_fnc_setSpeakerServer
*
* Public: No
*/

params [["_unit", objNull, [objNull]], ["_object", objNull, [objNull]], ["_slot", -1, [0]], ["_value", true, [true, 0]]];

if (!isServer || { isNull _unit }) exitWith { false };
if !([_object, _unit, REACH_SERVER] call FUNC(canReach)) exitWith {
    [QGVAR(notify), [LSTRING(outOfReach)], _unit] call CBA_fnc_targetEvent;
    false
};

[_object, _slot, _value] call FUNC(setSpeaker)
