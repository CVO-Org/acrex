#include "..\script_component.hpp"

/*
* Author: Zorn
* Server, every CHECK_INTERVAL: compares the slots with ACRE2. ACRE2 can give a radio a new ID or delete it, and other scripts
* can use its functions: then the slot follows, at once for another radio, after CHECK_MISSES checks in a row for none: removing
* the rack would delete a radio that is there after all. Slots that are being changed right now are left alone, their steps have their
* own time limits (acrex_racks_fnc_runJobs). Also clears destroyed racks.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] call acrex_racks_fnc_checkRacks
*
* Public: No
*/

{ [_x] call FUNC(clearRack) } forEach (GVAR(racks) select { !isNull _x && { !alive _x } });
GVAR(racks) = GVAR(racks) select { !isNull _x };

{
    private _object = _x;
    private _jobs = GVAR(jobs) select { (_x get "object") isEqualTo _object };
    private _racks = [_object] call acre_sys_rack_fnc_getVehicleRacks;
    private _known = [];

    {
        _x params ["_radio", "_rack", "_state"];
        private _slot = _forEachIndex;
        _known pushBack _rack;

        if (_state in [STATE_MOUNTING, STATE_TAKING]) then {
            if (_jobs findIf { (_x get "slot") == _slot } == -1) then {
                ERROR_3("%1: slot %2 was left in state %3, free again",_object,_slot,_state);
                if (_rack in _racks) then { [_object, _rack] call FUNC(removeRack) };
                [_object, _slot, "", "", STATE_EMPTY] call FUNC(setSlot);
            };
            continue
        };
        if (_state != STATE_MOUNTED) then { continue };

        private _mounted = "";
        if (_rack in _racks) then { _mounted = toLower ([_rack] call acre_sys_rack_fnc_getMountedRadio) };
        // [radio, checks in a row without it], only known to the server
        private _missed = format [QGVAR(missed_%1), _slot];
        if (_mounted isEqualTo _radio) then {
            _object setVariable [_missed, nil];
            // ACRE2 may have put the antenna on later than we took it off
            [_object, _rack] call FUNC(setInternalAntenna);
            continue
        };

        WARNING_4("%1: ACRE2 has '%2' in rack %3, not %4",_object,_mounted,_rack,_radio);
        if ("_id_" in _mounted) then {
            _object setVariable [_missed, nil];
            [_object, _slot, _mounted, _rack, STATE_MOUNTED] call FUNC(setSlot);
            continue
        };

        (_object getVariable [_missed, [_radio, 0]]) params ["_missedRadio", "_count"];
        // counted for the radio that was in this slot before
        if (_missedRadio isNotEqualTo _radio) then { _count = 0 };
        _count = _count + 1;
        if (_count < CHECK_MISSES) then {
            _object setVariable [_missed, [_radio, _count]];
            continue
        };
        _object setVariable [_missed, nil];
        if (_rack in _racks) then { [_object, _rack] call FUNC(removeRack) };
        [_object, _slot, "", "", STATE_EMPTY] call FUNC(setSlot);
    } forEach (_object getVariable [QGVAR(slots), []]);

    // a rack that came after the server had given up waiting for it
    if (_jobs findIf { (_x get "step") == STEP_RACK } != -1) then { continue };
    {
        WARNING_2("%1: rack %2 belongs to no slot, removed",_object,_x);
        [_object, _x] call FUNC(removeRack);
    } forEach (_racks - _known);
} forEach GVAR(racks);
