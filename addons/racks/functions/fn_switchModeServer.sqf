#include "..\script_component.hpp"

/*
* Author: Zorn
* Accepts or refuses a player's request for another mode. The request names the mode, so two players at the same moment don't
* switch it back and forth. Server only.
*
* Arguments:
* 0: Unit <OBJECT>
* 1: Object <OBJECT>
* 2: Slot, from 0 <NUMBER>
* 3: Mode <STRING>
*
* Return Value:
* Accepted <BOOL>
*
* Example:
* [player, _box, 0, "relay"] call acrex_racks_fnc_switchModeServer
*
* Public: No
*/

params [["_unit", objNull, [objNull]], ["_object", objNull, [objNull]], ["_slot", -1, [0]], ["_mode", "", [""]]];

if (!isServer || { isNull _unit }) exitWith { false };

private _radio = ((_object getVariable [QGVAR(slots), []]) param [_slot, [""]]) select SLOT_RADIO;
private _refused = "";
call {
    if !([_object, _unit, REACH_SERVER] call FUNC(canReach)) exitWith { _refused = LSTRING(outOfReach) };
    if (_mode isEqualTo MODE_RELAY && { _radio isNotEqualTo "" } && { !([_radio] call FUNC(canRelay)) }) exitWith { _refused = LSTRING(cantRelay) };
    if !([_object, _slot, _mode] call FUNC(setMode)) exitWith { _refused = LSTRING(cantRelay) };
};
private _message = [_refused, [LSTRING(nowOperator), LSTRING(nowRelay)] select (_mode isEqualTo MODE_RELAY)] select (_refused isEqualTo "");
[QGVAR(notify), [_message], _unit] call CBA_fnc_targetEvent;

_refused isEqualTo ""
