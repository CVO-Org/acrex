#include "..\script_component.hpp"

/*
* Author: Zorn
* Puts a new radio in a slot, e.g. at mission start. ACRE2 needs a player's machine for that: on an empty server it
* waits for the first one. Server only.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Slot, from 0 <NUMBER>
* 2: Radio class <STRING>
* 3: Channel, 0: as ACRE2 sets it; the AN/PRC-77 has no channels <NUMBER> (default: 0)
*
* Return Value:
* Accepted <BOOL>
*
* Example:
* [_box, 0, "ACRE_PRC152", 3] call acrex_racks_fnc_createRadio
*
* Public: No
*/

params [["_object", objNull, [objNull]], ["_slot", 0, [0]], ["_radio", "", [""]], ["_channel", 0, [0]]];

if (!isServer || { !alive _object }) exitWith { false };

private _state = ((_object getVariable [QGVAR(slots), []]) param [_slot, []]) param [SLOT_STATE, -1];
private _class = [_radio] call FUNC(getRadioClass);
if (_state != STATE_EMPTY || { _class isEqualTo "" }) exitWith {
    ERROR_4("%1: no radio %2 for slot %3, its state is %4",_object,_radio,_slot,_state);
    false
};

[_object, _slot, _class, objNull, _channel] call FUNC(addJob);

true
