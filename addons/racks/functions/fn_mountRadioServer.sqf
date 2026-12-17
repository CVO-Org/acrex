#include "..\script_component.hpp"

/*
* Author: Zorn
* Accepts or refuses the request to mount a radio. The first one gets the slot, it is taken from now on.
* acrex_racks_fnc_runJobs does the rest. Server only.
*
* Arguments:
* 0: Unit <OBJECT>
* 1: Object <OBJECT>
* 2: Slot, from 0 <NUMBER>
* 3: Radio ID <STRING>
*
* Return Value:
* Accepted <BOOL>
*
* Example:
* [player, _box, 0, "acre_prc152_id_1"] call acrex_racks_fnc_mountRadioServer
*
* Public: No
*/

params [["_unit", objNull, [objNull]], ["_object", objNull, [objNull]], ["_slot", -1, [0]], ["_radio", "", [""]]];

if (!isServer || { isNull _unit } || { !alive _object }) exitWith { false };

_radio = toLower _radio;
private _state = ((_object getVariable [QGVAR(slots), []]) param [_slot, []]) param [SLOT_STATE, -1];

private _refused = "";
call {
    if (_state == -1 || { !("_id_" in _radio) }) exitWith { _refused = LSTRING(mountFailed) };
    // the radio is out, its ACRE2 rack goes a moment later
    if (_state == STATE_TAKING) exitWith { _refused = LSTRING(slotClearing) };
    if (_state != STATE_EMPTY) exitWith { _refused = LSTRING(slotTaken) };
    if !([_object, _radio] call FUNC(isRadioAllowed)) exitWith { _refused = LSTRING(radioNotAllowed) };
    if !([_object, _unit, REACH_SERVER] call FUNC(canReach)) exitWith { _refused = LSTRING(outOfReach) };
    // the same radio in two slots: the second request comes before the first one is done
    if (GVAR(jobs) findIf { (_x get "radio") isEqualTo _radio } != -1) exitWith { _refused = LSTRING(mountFailed) };
};
if (_refused isNotEqualTo "") exitWith {
    INFO_6("%1: radio %2 of %3 not mounted in slot %4, its state is %5: %6",_object,_radio,_unit,_slot,_state,_refused);
    [QGVAR(notify), [_refused], _unit] call CBA_fnc_targetEvent;
    false
};

[_object, _slot, _radio, _unit] call FUNC(addJob);

true
