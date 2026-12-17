#include "..\script_component.hpp"

/*
* Author: Zorn
* Takes a radio out of a Radio Station Rack and gives it to the unit. Only once: when two players take it out at the same
* moment, the second one gets a message and no radio. Server only.
*
* Arguments:
* 0: Unit that gets the radio <OBJECT>
* 1: Object <OBJECT>
* 2: Slot, from 0 <NUMBER>
* 3: Radio ID <STRING>
*
* Return Value:
* Taken out <BOOL>
*
* Example:
* [player, _box, 0, "acre_prc152_id_1"] call acrex_racks_fnc_takeRadioServer
*
* Public: No
*/

params [["_unit", objNull, [objNull]], ["_object", objNull, [objNull]], ["_slot", -1, [0]], ["_radio", "", [""]]];

if (!isServer || { !alive _unit } || { !alive _object }) exitWith { false };

_radio = toLower _radio;
((_object getVariable [QGVAR(slots), []]) param [_slot, ["", "", -1]]) params ["_mounted", "_rack", "_state"];

private _refused = "";
call {
    if (_state != STATE_MOUNTED || { _mounted isNotEqualTo _radio }) exitWith { _refused = LSTRING(radioTaken) };
    // another script has taken it out, the slot doesn't know yet (acrex_racks_fnc_checkRacks): there would be two
    if (toLower ([_rack] call acre_sys_rack_fnc_getMountedRadio) isNotEqualTo _radio) exitWith { _refused = LSTRING(radioTaken) };
    if !([_object, _unit, REACH_SERVER] call FUNC(canReach)) exitWith { _refused = LSTRING(outOfReach) };
};
if (_refused isNotEqualTo "") exitWith {
    INFO_6("%1: radio %2 not taken out of slot %3 by %4, its state is %5: %6",_object,_radio,_slot,_unit,_state,_refused);
    [QGVAR(notify), [_refused], _unit] call CBA_fnc_targetEvent;
    false
};

[_object, _slot] call FUNC(clearSlot);
[_radio, _unit, _object] call FUNC(addHandover);

true
