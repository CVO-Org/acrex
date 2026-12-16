/*
* Author: Zorn
* Writes to this machine's log where the relay case, the ground spikes around it and the cables are: once, or also every
* 0.25 s for some seconds. Every ground spike that appears meanwhile gets handlers that log what damages it. For the mast
* change of a ground spike (mptest_fnc_scenarioCase, case 11).
*
* Arguments:
* 0: Title for the log <STRING>
* 1: Relay case <OBJECT>
* 2: Radio ID <STRING>
* 3: Go on for this many seconds <NUMBER> (default: 0)
*
* Return Value:
* None
*
* Example:
* ["mast off", _case, "acre_prc152_id_5", 3] call mptest_fnc_caseTrace
*
* Public: No
*/

params ["_title", "_case", "_radio", ["_seconds", 0]];

private _fnc_write = {
    params ["_title", "_case", "_radio"];
    private _spikes = (nearestObjects [_case, ["vhf30108Item", "vhf30108spike"], 50]) apply {
        [typeOf _x, netId _x, getPosASL _x, _case distance _x, _x getVariable ["acre_sys_gsa_connectedRadio", ""], alive _x, damage _x, vectorUp _x, getPosWorld _x]
    };
    private _ends = (allMissionObjects "acre_sys_core_connectorHelper") apply { [netId _x, getPosASL _x, if ( isServer ) then { owner _x } else { "-" }, attachedTo _x, count ropes _x] };
    private _object = [_radio] call acre_sys_radio_fnc_getRadioObject;
    if ( isNil "_object" ) then { _object = "nil" };
    ["R06", "INFO", format ["case trace, %1 | case at %2; ground spikes [class, net ID, ASL, m from the case, radio, alive, damage, vectorUp, getPosWorld] %3; cable ends [net ID, ASL, owner, attached to, ropes] %4; ACRE2's own cable ends %5; cable of the case (server) %6; radio object %7", _title, getPosASL _case, _spikes, _ends,
        missionNamespace getVariable ["acre_sys_core_connectorRopeHelpers", []], if ( isServer ) then { _case getVariable ["acrex_relay_portable_cable", []] } else { "-" }, _object]] call mptest_fnc_log;
};

// once per ground spike and machine: what damages it, HandleDamage only where it is local
mptest_caseSpike = {
    params ["_spike", "_how"];
    if ( isNull _spike || { !(typeOf _spike in ["vhf30108Item", "vhf30108spike"]) } || { _spike getVariable ["mptest_traced", false] } ) exitWith {};
    _spike setVariable ["mptest_traced", true];
    ["R06", "INFO", format ["case trace, ground spike seen | %1 %2 by %3: local %4, alive %5, damage %6, ASL %7", typeOf _spike, netId _spike, _how, local _spike, alive _spike, damage _spike, getPosASL _spike]] call mptest_fnc_log;
    mptest_caseSpikeLog = {
        params ["_event", "_spike", "_details"];
        private _count = (_spike getVariable ["mptest_tracedEvents", 0]) + 1;
        _spike setVariable ["mptest_tracedEvents", _count];
        if ( _count > 12 ) exitWith {};
        ["R06", "INFO", format ["case trace, ground spike %1 | %2 %3, alive %4, damage %5: %6", _event, typeOf _spike, netId _spike, alive _spike, damage _spike, _details]] call mptest_fnc_log;
    };
    _spike addEventHandler ["HandleDamage", {
        params ["_unit", "_selection", "_damage", "_source", "_projectile", "", "_instigator", "", "_directHit", "_context"];
        ["HandleDamage", _unit, format ["selection '%1', damage %2, source %3, projectile '%4', instigator %5, direct %6, context %7", _selection, _damage, _source, _projectile, _instigator, _directHit, _context]] call mptest_caseSpikeLog;
        nil
    }];
    _spike addEventHandler ["Dammaged", {
        params ["_unit", "_selection", "_damage", "", "", "_shooter", "_projectile"];
        ["Dammaged", _unit, format ["selection '%1', damage %2, shooter %3, projectile %4", _selection, _damage, _shooter, _projectile]] call mptest_caseSpikeLog;
    }];
    _spike addEventHandler ["Killed", {
        params ["_unit", "_killer", "_instigator", "_useEffects"];
        ["Killed", _unit, format ["killer %1, instigator %2, effects %3", _killer, _instigator, _useEffects]] call mptest_caseSpikeLog;
    }];
};

// the first one before anything else happens
isNil { [_title + ", before", _case, _radio] call _fnc_write };
if ( _seconds <= 0 ) exitWith {};

private _created = addMissionEventHandler ["EntityCreated", { params ["_entity"]; [_entity, "its creation"] call mptest_caseSpike }];
// in case the event doesn't come for this kind of object
private _frame = addMissionEventHandler ["EachFrame", {
    { [_x, "the search in each frame"] call mptest_caseSpike } forEach (nearestObjects [_thisArgs select 0, ["vhf30108Item", "vhf30108spike"], 50]);
}, [_case]];

[_title, _case, _radio, _seconds, _fnc_write, _created, _frame] spawn {
    params ["_title", "_case", "_radio", "_seconds", "_fnc_write", "_created", "_frame"];
    private _start = diag_tickTime;
    for "_i" from 1 to (_seconds * 4) do {
        waitUntil { diag_tickTime - _start >= _i * 0.25 };
        if ( isNull _case ) exitWith {};
        isNil { [format ["%1, %2 ms", _title, round ((diag_tickTime - _start) * 1000)], _case, _radio] call _fnc_write };
    };
    removeMissionEventHandler ["EntityCreated", _created];
    removeMissionEventHandler ["EachFrame", _frame];
};
