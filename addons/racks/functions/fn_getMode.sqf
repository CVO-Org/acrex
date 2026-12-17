#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the mode of a slot. With a radio that can't relay it is always Radio Operator Mode, whatever the slot is set to, unless the
* housing only has Relay Mode.
* The same on every machine.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Slot, from 0 <NUMBER> (default: 0)
*
* Return Value:
* "operator" or "relay" <STRING>
*
* Example:
* [_box, 0] call acrex_racks_fnc_getMode
*
* Public: Yes
*/

params [["_object", objNull, [objNull]], ["_slot", 0, [0]]];

private _mode = (_object getVariable [QGVAR(modes), []]) param [_slot, MODE_OPERATOR];
private _radio = ((_object getVariable [QGVAR(slots), []]) param [_slot, [""]]) select SLOT_RADIO;
if (_radio isNotEqualTo "" && { !([_radio] call FUNC(canRelay)) && { MODE_OPERATOR in ([_object] call FUNC(getModes)) } }) exitWith { MODE_OPERATOR };

_mode
