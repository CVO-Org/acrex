#include "..\script_component.hpp"

/*
* Author: Zorn
* Changes one slot of a Radio Station Rack, on every machine. Server only.
* CBA event "acrex_racks_slotChanged" on every machine: [object, slot, radio ID, state], e.g. to show the radio in the model.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Slot, from 0 <NUMBER>
* 2: Radio ID, "" for none <STRING>
* 3: ID of its ACRE2 rack, "" for none <STRING>
* 4: State, STATE_* <NUMBER>
*
* Return Value:
* None
*
* Example:
* [_box, 0, "", "", 0] call acrex_racks_fnc_setSlot
*
* Public: No
*/

params ["_object", "_slot", "_radio", "_rack", "_state"];

private _slots = +(_object getVariable [QGVAR(slots), []]);
private _old = _slots param [_slot, []];
if (_old isEqualTo [] || { _old isEqualTo [_radio, _rack, _state] }) exitWith {};

_slots set [_slot, [_radio, _rack, _state]];
_object setVariable [QGVAR(slots), _slots, true];

[QGVAR(slotChanged), [_object, _slot, _radio, _state]] call CBA_fnc_globalEvent;
