#include "..\script_component.hpp"

/*
* Author: Zorn
* Server, every frame: goes on with every radio that is being mounted or taken out (steps: STEP_*).
* Mounting: wait until no other rack is being added to the object (ACRE2 remembers one player per object for that), let
* ACRE2 add the rack, have the player's machine take the radio out of the inventory, put it in the rack.
* The radio belongs to the player until their machine has reported that it is out (acrex_racks_fnc_radioReleased), then to
* the server. When the player is gone or doesn't answer, the inventory the server sees decides.
* Known gap: the player's machine crashes right after it has taken the radio out, before the server sees the changed inventory
* or gets the report. If the unit is deleted too, the radio is lost with it. Better than a second one.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] call acrex_racks_fnc_runJobs
*
* Public: No
*/

private _now = CBA_missionTime;

{
    private _job = _x;
    private _object = _job get "object";
    private _slot = _job get "slot";
    private _late = _now > (_job get "until");

    // destroyed and deleted objects: acrex_racks_fnc_clearRack
    if (isNull _object) then { _job set ["done", true] };
    if (!alive _object || { _job getOrDefault ["done", false] }) then { continue };

    switch (_job get "step") do {
        case STEP_WAIT: {
            private _busy = GVAR(jobs) findIf { (_x get "object") isEqualTo _object && { (_x get "step") in [STEP_RACK, STEP_ID] } } != -1;
            private _ready = !_busy && { [_object] call acre_api_fnc_areVehicleRacksInitialized } && { ([] call CBA_fnc_players) findIf RACKS_READY != -1 };
            if (_ready) exitWith {
                private _class = [_job get "radio"] call FUNC(getRadioClass);
                // the mode of the slot is looked at once the rack is there (acrex_racks_fnc_updateAccess)
                private _allowed = [[], ["external"]] select (_object getVariable [QGVAR(open), true]);
                _job set ["racks", +([_object] call acre_sys_rack_fnc_getVehicleRacks)];
                _job set ["step", STEP_RACK];
                _job set ["until", _now + TIMEOUT_RACK];
                // a new radio comes with its rack, one of a player later
                [_object, [
                    getText (configFile >> QGVAR(radios) >> _class >> "rack"),
                    getText (configFile >> "CfgWeapons" >> _class >> "displayName"),
                    "RSR", true, _allowed, [], ["", _class] select (_job get "new"), [], []
                ], false, RACKS_READY] call acre_api_fnc_addRackToVehicle;
            };
            // a new radio waits for the first player
            if (_late && { !(_job get "new") }) then { [_job, LSTRING(mountFailed)] call FUNC(cancelJob) };
        };

        case STEP_RACK: {
            private _wanted = getText (configFile >> QGVAR(radios) >> ([_job get "radio"] call FUNC(getRadioClass)) >> "rack");
            private _racks = ([_object] call acre_sys_rack_fnc_getVehicleRacks) - (_job get "racks");
            private _rack = _racks param [_racks findIf { ([_x] call acre_sys_rack_fnc_getRackBaseClassname) == _wanted }, ""];
            // the rack's ID is there before its data
            if (_rack isNotEqualTo "" && { !isNil { [_rack, "getState", "allowed"] call acre_sys_data_fnc_dataEvent } }) exitWith {
                _job set ["rack", _rack];
                [_object, _slot, _job get "radio", _rack, STATE_MOUNTING] call FUNC(setSlot);
                [_object] call FUNC(announceRacks);
                [_object, _rack] call FUNC(setInternalAntenna);
                // the lid can have moved in the meantime
                [_object] call FUNC(updateAccess);
                if (_job get "new") exitWith {
                    _job set ["step", STEP_ID];
                    _job set ["until", _now + TIMEOUT_ID];
                };
                _job set ["step", STEP_RELEASE];
                _job set ["until", _now + TIMEOUT_RELEASE];
                [QGVAR(releaseRadio), [_job get "unit", _job get "radio", _job get "id", _object], _job get "unit"] call CBA_fnc_targetEvent;
            };
            if (_late) then { [_job, LSTRING(mountFailed)] call FUNC(cancelJob) };
        };

        case STEP_RELEASE: {
            if (_job get "released") exitWith { [_job] call FUNC(finishMount) };

            private _unit = _job get "unit";
            private _radio = _job get "radio";
            // the unit of a player who leaves can be deleted: then the last look at the inventory counts
            if (!isNull _unit) then { _job set ["seen", [_unit, _radio] call FUNC(hasRadio)] };
            if ([_unit, _job get "remote"] call FUNC(isGone)) then {
                // what the player's machine has sent last may still come
                private _since = _job getOrDefault ["gone", _now, true];
                if (_now - _since > GONE_TIME) then { _late = true };
            };
            if (!_late) exitWith {};

            if (_job getOrDefault ["seen", true]) exitWith {
                INFO_3("%1: radio %2 stays with %3, not mounted",_object,_radio,_unit);
                [_job, LSTRING(mountFailed)] call FUNC(cancelJob);
            };
            // not in the inventory any more: the report got lost, the radio is ours
            [_job] call FUNC(finishMount);
        };

        case STEP_ID: {
            private _radio = toLower ([_job get "rack"] call acre_sys_rack_fnc_getMountedRadio);
            if ("_id_" in _radio) exitWith {
                _job set ["radio", _radio];
                [_job] call FUNC(finishMount);
            };
            if (_late) then { [_job, LSTRING(mountFailed)] call FUNC(cancelJob) };
        };

        case STEP_REMOVE: {
            if (!_late) exitWith {};
            [_object, _job get "rack"] call FUNC(removeRack);
            [_object, _slot, "", "", STATE_EMPTY] call FUNC(setSlot);
            _job set ["done", true];
            // Zeus has replaced it: nobody gets in between
            (_job getOrDefault ["next", []]) params [["_next", ""], ["_channel", 0]];
            if (_next isNotEqualTo "") then { [_object, _slot, _next, _channel] call FUNC(createRadio) };
        };
    };
} forEach GVAR(jobs);

GVAR(jobs) = GVAR(jobs) select { !(_x getOrDefault ["done", false]) };

[] call FUNC(runHandovers);
