/*
* Author: Zorn
* Radio Station Racks (addon racks) on a dedicated server with two clients, a round of its own: tools\mptest-local.ps1 -Racks.
* Part of mptest_fnc_scenario and only called from there: uses its local functions and variables (_fnc_ask, _fnc_check,
* _player1, ...). The round ends at once when a radio, a rack, an answer or a player is missing, or on a script error on any machine:
* throws the reason, mptest_fnc_scenarioOnly catches it. Plain boxes are the racks. Client 2 leaves at the end, in the middle of mounting and taking out.
*
* Arguments:
* 0: "before": before client 2 joins, "after": everything else <STRING>
*
* Return Value:
* None
*
* Example:
* "before" call mptest_fnc_scenarioRacks;
*
* Public: No
*/

// states of a slot and steps of a mounting (addons\racks\script_component.hpp)
#define EMPTY 0
#define MOUNTING 1
#define MOUNTED 2
#define TAKING 3
#define STEP_RELEASE 2
#define STEP_REMOVE 4
// as ACRE2's server looks for doubled radios every 10 s
#define DOUBLE_TIME 13
#define ROUNDS 3

params ["_phase"];

private _fnc_act = { // [unit, step, arguments ...] -> answer
    params ["_unit"];
    private _answer = [_unit, "racks", _this select [1], 60] call _fnc_ask;
    if ( _answer isEqualTo [] ) then { throw format ["no answer from %1 to '%2'", name _unit, _this select 1] };
    call _fnc_errors;
    _answer
};
// a script error anywhere (mptest_fnc_preInit)
private _fnc_errors = { if ( mptest_scriptError isNotEqualTo "" ) then { throw ("script error, " + mptest_scriptError) } };
private _fnc_newRadio = { // [unit, class] -> its ID
    params ["_unit", "_class"];
    private _new = ([_unit, "newRadio", _class] call _fnc_act) param [0, ""];
    if ( _new isEqualTo "" ) then { throw format ["%1 got no %2", name _unit, _class] };
    _new
};
private _fnc_setUp = {
    private _ready = [_this, "setUp"] call _fnc_act;
    if !( _ready select 0 ) then { throw format ["%1 isn't set up | [ready, backpack, items] %2", name _this, _ready] };
};
private _fnc_note = { ["R06", "INFO", "2P racks, " + _this] call mptest_fnc_log };
private _fnc_verdict = { params ["_ok", "_text"]; ["R06", _ok, "racks, " + _text] call _fnc_check };

// what the server and the clients know about a rack, written to the log
private _fnc_states = {
    params ["_title", "_object", "_units"];
    private _states = [["state", _object] call mptest_fnc_racksAct];
    { _states pushBack ([_x, "state", _object] call _fnc_act) } forEach _units;
    { format ["%1, %2 | [slots [radio, rack, state], racks, radios in them, power, antennas] %3", _title, ["server", "client 1", "client 2"] select _forEachIndex, _x] call _fnc_note } forEach _states;
    _states
};
// every machine: these radios in the slots ("" for none), in as many ACRE2 racks, on battery, each with one antenna
private _fnc_has = {
    params ["_states", "_radios"];
    private _mounted = _radios - [""];
    _states findIf {
        _x params [["_slots", []], ["_racks", []], ["_inRacks", []], ["_power", []], ["_antennas", []]];
        (_slots apply { _x select 0 }) isNotEqualTo _radios
        || { _slots findIf { (_x select 2) != ([MOUNTED, EMPTY] select ((_x select 0) isEqualTo "")) } != -1 }
        || { count _racks != count _mounted }
        || { (_inRacks - _mounted) isNotEqualTo [] } || { (_mounted - _inRacks) isNotEqualTo [] }
        || { _power findIf { _x isNotEqualTo "BAT" } != -1 }
        || { _antennas findIf { count _x != 1 } != -1 }
    } == -1
};
private _fnc_box = {
    params ["_offset", "_slots"];
    private _box = createVehicle ["Box_NATO_Equip_F", _site vectorAdd _offset, [], 0, "CAN_COLLIDE"];
    _box allowDamage false;
    [_box, [["slots", _slots]]] call acrex_racks_fnc_initRack;
    _box
};
// mounts and waits: [unit, object, slot, radio] -> ms until the slot is ready
private _fnc_mount = {
    params ["_unit", "_object", "_slot", "_radio"];
    private _start = diag_tickTime;
    [_unit, "mountAt", _object, _slot, _radio, 0] call _fnc_act;
    private _ok = [{ (((_object getVariable ["acrex_racks_slots", []]) param [_slot, []]) param [2, -1]) == MOUNTED }, 15] call _fnc_waitFor;
    if ( !_ok ) then { throw format ["radio '%1' didn't get into slot %2 within 15 s | slots %3", _radio, _slot + 1, _object getVariable ["acrex_racks_slots", []]] };
    round (1000 * (diag_tickTime - _start))
};
private _fnc_holds = { [_player1, _player2] apply { ([_x, "holds"] call _fnc_act) param [0, []] } };

// a flat place away from the base
private _positions = createHashMapFromArray (mptest_points apply { [_x select 0, _x select 2] });
private _site = (_positions get "base") vectorAdd [0, 60, 0];
_site set [2, 0];

call _fnc_errors;
if ( _phase isEqualTo "before" ) exitWith {
    [_player1, "teleport", [_site vectorAdd [0, -3, 0]]] call _fnc_ask;
    uiSleep 2;
    _player1 call _fnc_setUp;
    mptest_racksBefore = [[0, 0, 0], 2] call _fnc_box;
    private _radio = [_player1, "ACRE_PRC152"] call _fnc_newRadio;
    private _time = [_player1, mptest_racksBefore, 1, _radio] call _fnc_mount;
    uiSleep 2;
    private _states = ["mounted before client 2 joins", mptest_racksBefore, [_player1]] call _fnc_states;
    [_time >= 0 && { [_states, ["", _radio]] call _fnc_has }, format ["mounted by client 1 | radio '%1' in slot 2 after %2 ms", _radio, _time]] call _fnc_verdict;
    mptest_racksRadio = _radio;
};

// ---------------------------------------------------------------- the late joiner
private _box = mptest_racksBefore;
private _radio = mptest_racksRadio;
private _both = [_player1, _player2];
{ [_x, "teleport", [_site vectorAdd [2 * _forEachIndex - 1, -3, 0]]] call _fnc_ask } forEach _both;
uiSleep 3;
{ _x call _fnc_setUp } forEach _both;
private _states = ["client 2 has joined", _box, _both] call _fnc_states;
[[_states, ["", _radio]] call _fnc_has, "late joiner: knows the slots, the radio, its battery and its antenna"] call _fnc_verdict;

[_player2, "takeAt", _box, 1, _radio, 0] call _fnc_act;
uiSleep DOUBLE_TIME;
_states = ["taken out by client 2", _box, _both] call _fnc_states;
private _holds = call _fnc_holds;
[[_states, ["", ""]] call _fnc_has && { _holds isEqualTo [[], [_radio]] }, format ["late joiner takes the radio out: only they have it, no rack left anywhere | carried %1", _holds]] call _fnc_verdict;

// ---------------------------------------------------------------- both mount at the same moment, the same slot
private _radios = [[_player1, "ACRE_PRC148"] call _fnc_newRadio, _radio];
for "_round" from 1 to ROUNDS do {
    private _when = serverTime + 3;
    private _asks = _both apply { [_x, "racks", ["mountAt", _box, 0, _radios select (_both find _x), _when]] call _fnc_send };
    private _times = _asks apply { ([_x, 30] call _fnc_answer) param [0, -1] };
    uiSleep DOUBLE_TIME;
    private _title = format ["both mount at the same moment, round %1", _round];
    _states = [_title, _box, _both] call _fnc_states;
    _holds = call _fnc_holds;
    private _in = ([_box] call acrex_racks_fnc_getRadios) select 0;
    private _winner = _radios find _in;
    private _wanted = [[_radios select 0], [_radios select 1]];
    if ( _winner != -1 ) then { _wanted set [_winner, []] };
    [_winner != -1 && { [_states, [_in, ""]] call _fnc_has } && { _holds isEqualTo _wanted },
        format ["%1: one is mounted, the other stays with its player | %2 ms apart, mounted '%3', carried %4", _title, round (1000 * abs ((_times select 0) - (_times select 1))), _in, _holds]] call _fnc_verdict;

    if ( _winner == -1 ) then { throw format ["no radio in the rack, nothing to take out | slots %1", _box getVariable ["acrex_racks_slots", []]] };

    // ------------------------------------------------------------ and take it out at the same moment
    _when = serverTime + 3;
    _asks = _both apply { [_x, "racks", ["takeAt", _box, 0, _in, _when]] call _fnc_send };
    _times = _asks apply { ([_x, 30] call _fnc_answer) param [0, -1] };
    uiSleep DOUBLE_TIME;
    _title = format ["both take it out at the same moment, round %1", _round];
    _states = [_title, _box, _both] call _fnc_states;
    _holds = call _fnc_holds;
    private _all = (_holds select 0) + (_holds select 1);
    private _found = +_all;
    _found sort true;
    private _expected = +_radios;
    _expected sort true;
    [[_states, ["", ""]] call _fnc_has && { _found isEqualTo _expected },
        format ["%1: one gets it, two radios as before with their old IDs | %2 ms apart, carried %3", _title, round (1000 * abs ((_times select 0) - (_times select 1))), _holds]] call _fnc_verdict;

    // one radio each for the next round
    private _index = (_holds apply { count _x }) find 2;
    if ( _index != -1 && { _round < ROUNDS } ) then {
        { [_x, "clear"] call _fnc_act } forEach _both;
        _radios = [[_player1, "ACRE_PRC148"] call _fnc_newRadio, [_player2, "ACRE_PRC152"] call _fnc_newRadio];
        uiSleep 3;
    } else {
        _radios = [(_holds select 0) param [0, ""], (_holds select 1) param [0, ""]];
    };
    if ( _round < ROUNDS && { "" in _radios } ) then { throw format ["a player has no radio for the next round | carried %1", _holds] };
};

// ---------------------------------------------------------------- two slots at the same moment: ACRE2 adds one rack at a time
{ [_x, "clear"] call _fnc_act } forEach _both;
_radios = [[_player1, "ACRE_PRC148"] call _fnc_newRadio, [_player2, "ACRE_PRC152"] call _fnc_newRadio];
uiSleep 3;
private _when = serverTime + 3;
private _asks = _both apply { [_x, "racks", ["mountAt", _box, _both find _x, _radios select (_both find _x), _when]] call _fnc_send };
{ [_x, 30] call _fnc_answer } forEach _asks;
uiSleep DOUBLE_TIME;
_states = ["both slots at the same moment", _box, _both] call _fnc_states;
_holds = call _fnc_holds;
[[_states, _radios] call _fnc_has && { _holds isEqualTo [[], []] }, format ["two slots filled at the same moment, one by each player | radios %1, carried %2", _radios, _holds]] call _fnc_verdict;

// ---------------------------------------------------------------- deleted with two radios in it
deleteVehicle _box;
uiSleep 3;
private _left = (nearestObjects [[-1000, -1000], ["ACRE_baseRack"], 1, true]) select { isNull (_x getVariable ["acre_sys_rack_rackVehicle", objNull]) };
[isNull _box && { _left isEqualTo [] } && { acrex_racks_jobs isEqualTo [] }, format ["deleted with two radios: no rack left | %1", _left]] call _fnc_verdict;

// ---------------------------------------------------------------- client 2 leaves in the middle of it
// slot 1: the radio is out of the inventory, the server hasn't heard of it. Slot 2: the radio is still in the inventory.
// Slot 3: taken out, not yet with the player
_box = [[0, 3, 0], 3] call _fnc_box;
private _given = ["ACRE_PRC152", "ACRE_PRC152", "ACRE_PRC152"] apply { private _new = [_player2, _x] call _fnc_newRadio; uiSleep 1; _new };
_given params ["_out", "_still", "_taken"];
private _times = [[0, _out], [2, _taken]] apply { [_player2, _box, _x select 0, _x select 1] call _fnc_mount };
format ["client 2 leaves, start | radios %1, mounted after %2 ms", _given, _times] call _fnc_note;
uiSleep 3;

// as acrex_racks_fnc_runJobs does it, without asking the player's machine
private _fnc_silent = {
    params ["_slot", "_radio", "_rack"];
    [_box, _slot, _radio, _player2] call acrex_racks_fnc_addJob;
    private _job = acrex_racks_jobs select (count acrex_racks_jobs - 1);
    _job set ["rack", _rack];
    _job set ["step", STEP_RELEASE];
    // longer than it takes to leave
    _job set ["until", CBA_missionTime + 300];
    [_box, _slot, _radio, _rack, MOUNTING] call acrex_racks_fnc_setSlot;
};
isNil {
    private _slots = _box getVariable "acrex_racks_slots";
    // slot 1: the radio has left the inventory and isn't in the rack yet
    private _rack = (_slots select 0) select 1;
    [_rack, _out] call acrex_racks_fnc_emptyRack;
    [0, _out, _rack] call _fnc_silent;
    // slot 2: nothing has happened to the radio yet
    [1, _still, ""] call _fnc_silent;
    // slot 3: as acrex_racks_fnc_takeRadioServer does it
    _rack = (_slots select 2) select 1;
    [_rack, _taken] call acrex_racks_fnc_emptyRack;
    [_box, 2, "", _rack, TAKING] call acrex_racks_fnc_setSlot;
    acrex_racks_jobs pushBack createHashMapFromArray [["id", -1], ["object", _box], ["slot", 2], ["radio", ""], ["rack", _rack], ["step", STEP_REMOVE], ["until", CBA_missionTime + 1]];
    acrex_racks_handovers pushBack createHashMapFromArray [["id", -2], ["radio", _taken], ["unit", _player2], ["remote", true], ["pos", [_box] call acrex_racks_fnc_getGroundPos]];
};
format ["client 2 leaves, everything open | jobs %1, handovers %2", count acrex_racks_jobs, count acrex_racks_handovers] call _fnc_note;

mptest_plannedDeath = true;
"STOP client2" call _fnc_runner;
private _gone = [{ count ([] call CBA_fnc_players) < 2 }, 60] call _fnc_waitFor;
[{ acrex_racks_jobs isEqualTo [] && { acrex_racks_handovers isEqualTo [] } }, 20] call _fnc_waitFor;
uiSleep 2;
// nobody has to wait for a respawn
_player2 = objNull;
mptest_scenarioUnits set [1, objNull];
_states = ["client 2 has left", _box, [_player1]] call _fnc_states;
private _ground = [];
{ _ground append (((getItemCargo _x) select 0) apply { toLower _x }) } forEach (nearestObjects [_box, ["GroundWeaponHolder"], 6]);
[_gone && { [_states, [_out, "", ""]] call _fnc_has }, format ["client 2 leaves, radio out of the inventory but not reported: it is mounted, the other two slots are empty | left %1, radio '%2'", _gone, _out]] call _fnc_verdict;
[_taken in _ground && { { _x isEqualTo _taken } count _ground == 1 }, format ["client 2 leaves, radio taken out but not received: it lies at the rack | radio '%1', on the ground %2", _taken, _ground]] call _fnc_verdict;
[!(_still in _ground) && { acrex_racks_jobs isEqualTo [] } && { acrex_racks_handovers isEqualTo [] }, format ["client 2 leaves with the radio in the inventory: it stays there, nothing left to do | radio '%1'", _still]] call _fnc_verdict;
deleteVehicle _box;
call _fnc_errors;
