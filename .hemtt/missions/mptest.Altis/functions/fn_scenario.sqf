/*
* Author: Zorn
* The unattended two-player scenario for the relays (dedicated server, scheduled). Runs only with a file scenario.txt
* in the mission (tools\mptest-pack.ps1 -Scenario); tools\mptest-local.ps1 starts the server and both clients.
* The server leads: it tells the runner when to start each client (lines "[ACREX_MPSCENARIO] ..." in the server RPT),
* lets the clients act and measure (mptest_fnc_scenarioClient) and logs PASS / FAIL under the ids of the checklist:
*   R09 no racks while the server is empty, racks after the first player joined
*   R01 a player joining later sees the same relay list, with a relay switched off before
*   R02 both clients see the same rack radio IDs
*   R03 two players reach each other only over the relay; how long the start of a transmission is missing
*   R04 switching off the rack radio stops the relay for both
*   R05 destroying the tower stops it for both, also in the middle of a transmission
*   R06 the same for a tower created by a client, as Zeus does; deleting it
*   R08 six more relays, both players transmit at once: open requests in ACRE2's signal queue, delay of the direct signal
*   E01 player tasks: the same state on both clients, also for the late joiner, after answers from either client
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] spawn mptest_fnc_scenario;
*
* Public: No
*/

// seconds without players before the first client starts
#define EMPTY_TIME 60

// 9.9 km apart, ACRE2 needs seconds for the direct signal and only ms for the paths over the medium relay (found 2026-12-15)
#define SLOW_POINTS [[19450, 17250, 0], [20744.1, 7420.37, 0]]

// the moving receiver: m/s, seconds, and when the movement starts
#define MOVE_SPEED 60
#define MOVE_TIME 20
#define MOVE_START 8

// the start of a transmission over a relay may come this many ms later than a direct one (median)
#define MAX_EXTRA_DELAY 200

if ( !isServer || { !canSuspend } ) exitWith {};

private _fnc_runner = {
    // the runner closes the clients after this: their units die then
    if ( _this isEqualTo "DONE" ) then { mptest_plannedDeath = true };
    diag_log text ("[ACREX_MPSCENARIO] " + _this);
};

// clients whose player died without the scenario wanting it, until their next teleport: they stand somewhere else with
// other radios. Results meanwhile say nothing about the mod, only the death itself counts as failed
mptest_misplaced = [];
private _fnc_result = {
    params ["_test", "_status", "_text"];
    if ( mptest_misplaced isNotEqualTo [] && { _status in ["PASS", "FAIL"] } ) then {
        _text = format ["2P not valid, a player died before (would be %1) | %2", _status, _text];
        _status = "INFO";
    };
    [_test, _status, _text] call mptest_fnc_log;
};
private _fnc_check = {
    params ["_test", "_ok", "_details"];
    [_test, ["FAIL", "PASS"] select _ok, "2P " + _details] call _fnc_result;
};

private _fnc_waitFor = {
    params ["_condition", "_timeout"];
    private _end = diag_tickTime + _timeout;
    waitUntil { uiSleep 0.25; (call _condition) || { diag_tickTime > _end } };
    call _condition
};

// the two players, and the IDs of their PRC-152
private _player1 = objNull;
private _player2 = objNull;
private _radio1 = "";
private _radio2 = "";
private _bodies = [[], []]; // their units from before a respawn

mptest_scenarioUnits = [objNull, objNull];
mptest_respawns = [];   // [[old unit, new unit], ...]
addMissionEventHandler ["EntityRespawned", { params ["_new", "_old"]; mptest_respawns pushBack [_old, _new] }];
mptest_plannedDeath = false;
mptest_lastSteps = createHashMap;
addMissionEventHandler ["EntityKilled", {
    params ["_unit", "_killer"];
    // also called for destroyed towers
    private _number = 1 + (mptest_scenarioUnits find _unit);
    if ( isNull _unit || { _number == 0 } ) exitWith {};
    // also the proof that this handler notices a death
    if ( mptest_plannedDeath ) exitWith { ["E01", "INFO", format ["2P planned death | client %1", _number]] call mptest_fnc_log };
    mptest_misplaced pushBackUnique _number;
    ["E01", "FAIL", format ["2P unplanned death | client %1 died at %2 during its step '%3', killer %4. Results until its next teleport don't count",
        _number, (getPosATL _unit) apply { round _x }, mptest_lastSteps getOrDefault [_number, "?"], _killer]] call mptest_fnc_log;
}];

// after a respawn a client has a new unit with new radios: take over both. Never keep the old ones
private _refreshing = false;
private _names = ["", ""];
private _fnc_refresh = {
    if ( _refreshing ) exitWith {};
    _refreshing = true;
    {
        // not there yet, or fine
        if ( isNull _x ) then { continue };
        if ( alive _x ) then { _names set [_forEachIndex, name _x]; continue };
        private _name = _names select _forEachIndex;
        private _body = _x;
        private _unit = _body;
        // the new unit belongs to the server for a moment (client IDs start at 3)
        [{
            _unit = _body;
            { if ( (_x select 0) isEqualTo _unit ) then { _unit = _x select 1 } } forEach mptest_respawns;
            // the event didn't come: the living player with this name
            if ( _unit isEqualTo _body ) then { _unit = (([] call CBA_fnc_players) select { alive _x && { name _x isEqualTo _name } }) param [0, _body] };
            _unit isNotEqualTo _body && { alive _unit } && { owner _unit > 2 }
        }, 30] call _fnc_waitFor;
        if ( _unit isEqualTo _body || { !alive _unit } ) then {
            ["E01", "FAIL", format ["2P respawn | client %1 has no new unit within 30 s, respawns %2, players [unit, name, alive, owner] %3", _forEachIndex + 1, mptest_respawns,
                ([] call CBA_fnc_players) apply { [_x, name _x, alive _x, owner _x] }]] call mptest_fnc_log;
            continue;
        };
        (_bodies select _forEachIndex) pushBack _body;
        mptest_scenarioUnits set [_forEachIndex, _unit];
        private _radio = ([_unit, "radio", [_unit call _fnc_speakerId], 40] call _fnc_ask) param [0, ""];
        if ( _forEachIndex == 0 ) then { _player1 = _unit; _radio1 = _radio } else { _player2 = _unit; _radio2 = _radio };
        ["E01", "INFO", format ["2P respawn | client %1 goes on with its new unit (owner %2) and the radio '%3'", _forEachIndex + 1, owner _unit, _radio]] call mptest_fnc_log;
    } forEach [_player1, _player2];
    _refreshing = false;
};
// the unit this client has now, for a unit from before a respawn
private _fnc_current = {
    params ["_unit"];
    private _index = _bodies findIf { _unit in _x };
    if ( _index == -1 ) exitWith { _unit };
    [_player1, _player2] select _index
};

// start a step on a client / wait for its answer ([] when none came)
mptest_askCount = 0;
private _fnc_send = {
    params ["_unit", "_action", ["_arguments", []]];
    _unit = [_unit] call _fnc_current;
    private _number = 1 + (mptest_scenarioUnits find _unit);
    mptest_lastSteps set [_number, _action];
    if ( _action isEqualTo "teleport" ) then { mptest_misplaced = mptest_misplaced - [_number] };
    mptest_askCount = mptest_askCount + 1;
    private _key = format ["mptest_answer_%1", mptest_askCount];
    [_key, _action, _arguments] remoteExec ["mptest_fnc_scenarioClient", _unit];
    _key
};
private _fnc_answer = {
    params ["_key", "_timeout"];
    [{ !isNil { missionNamespace getVariable _key } }, _timeout] call _fnc_waitFor;
    private _answer = missionNamespace getVariable [_key, []];
    if ( _answer isEqualTo [] ) then { ["E01", false, format ["client answer | nothing for %1 within %2 s", _key, _timeout]] call _fnc_check };
    call _fnc_refresh;
    _answer
};
private _fnc_ask = {
    params ["_unit", "_action", ["_arguments", []], ["_timeout", 30]];
    [[_unit, _action, _arguments] call _fnc_send, _timeout] call _fnc_answer
};

// the player's client runs the mission (initPlayerLocal.sqf), so it gets remote calls
private _fnc_clientUp = {
    params ["_unit"];
    [{ _unit getVariable ["mptest_clientUp", false] }, 180] call _fnc_waitFor
};

private _fnc_speakerId = { 100 + owner _this };

// _from transmits with the PRC-152 for some seconds, the answer is what _to receives
private _fnc_transmit = {
    params ["_from", "_to", ["_seconds", 3], ["_probe", false]];
    call _fnc_refresh;
    _from = [_from] call _fnc_current;
    _to = [_to] call _fnc_current;
    private _radio = [_radio1, _radio2] select (_from isEqualTo _player2);
    private _answer = [_to, "listen", [_from call _fnc_speakerId, _from, _radio, _seconds, objNull, [], _probe], _seconds + 20] call _fnc_ask;
    if ( _answer isEqualTo [] ) then { _answer = [-1, 0, -1, "", -1, 0, [], -1, -1, [], [], [], [], 0, [], [], [0, 0, 0, []], [], []] };
    _answer
};

private _fnc_median = {
    params ["_values"];
    private _sorted = +_values;
    _sorted sort true;
    _sorted select floor (count _sorted / 2)
};

// the relay of an object in a client's list: [id, class, active, alive, rack radios, their on/off states, terminal there, usable]
private _fnc_relayOf = {
    params ["_list", "_id"];
    _list param [_list findIf { (_x select 0) isEqualTo _id }, []]
};
private _fnc_relays = { ([_this, "relays"] call _fnc_ask) param [0, []] };
private _fnc_idOf = {
    private _object = _this;
    ((call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _object }) param [0, createHashMap] getOrDefault ["id", -1]
};

// only the named cases, or only the Radio Station Racks, as short as possible: tools\mptest-local.ps1 -Only, -Racks
if ( "only " in (loadFile "scenario.txt") || { "radio racks" in (loadFile "scenario.txt") } ) exitWith {
    call mptest_fnc_scenarioOnly;
    "DONE" call _fnc_runner;
};

// ---------------------------------------------------------------- R09 empty server
[{ !isNil "mptest_pairs" }, 120] call _fnc_waitFor;
uiSleep ([EMPTY_TIME, 10] select ("relay case" in (loadFile "scenario.txt")));
private _players = [] call CBA_fnc_players;
private _racks = (call acrex_relay_fnc_getRelays) apply { count ([_x getOrDefault ["rackObject", objNull]] call acre_api_fnc_getVehicleRacks) };
["R09", _players isEqualTo [] && { count _racks == 2 } && { _racks findIf { _x > 0 } == -1 },
    format ["empty server: no racks yet | mission running %1 s, players %2, racks per relay %3", round CBA_missionTime, count _players, _racks]] call _fnc_check;

"START client1" call _fnc_runner;
if !( [{ count ([] call CBA_fnc_players) >= 1 }, 240] call _fnc_waitFor ) exitWith {
    ["E01", false, "first client joined | not within 240 s"] call _fnc_check;
    "DONE" call _fnc_runner;
};
_player1 = ([] call CBA_fnc_players) select 0;
mptest_scenarioUnits set [0, _player1];
private _joined = diag_tickTime;

private _fnc_racksReady = {
    private _relays = call acrex_relay_fnc_getRelays;
    _relays isNotEqualTo [] && { _relays findIf {
        private _expected = count getArray (configOf (_x get "object") >> "acrex_relay_racks");
        count ([_x getOrDefault ["rackObject", objNull]] call acre_api_fnc_getVehicleRacks) < _expected
    } == -1 }
};
private _racksReady = [_fnc_racksReady, 120] call _fnc_waitFor;
["R09", _racksReady, format ["racks after the first player | all racks there: %1, %2 s after the player joined", _racksReady, round (diag_tickTime - _joined)]] call _fnc_check;

// no racks: does ACRE2 initialise them when asked again, now that the client is up? (only a hint for the cause)
if ( !_racksReady ) then {
    private _rackObjects = ((call acrex_relay_fnc_getRelays) apply { _x getOrDefault ["rackObject", objNull] }) select { !isNull _x };
    private _fnc_initialized = { _rackObjects apply { [_x] call acre_api_fnc_areVehicleRacksInitialized } };
    private _before = call _fnc_initialized;
    { [_x, {true}] call acre_api_fnc_initVehicleRacks } forEach _rackObjects;
    [{ !(false in (call _fnc_initialized)) }, 15] call _fnc_waitFor;
    ["R09", "INFO", format ["2P racks asked again | initialised before %1, after %2", _before, call _fnc_initialized]] call mptest_fnc_log;
};

// enough for tools\mptest-local.ps1 -RacksOnly
"RACKS checked" call _fnc_runner;

[_player1] call _fnc_clientUp;
// client 2 starts after this, whatever the answer is
private _ready1 = [_player1, "ready", [_player1 call _fnc_speakerId], 350] call _fnc_ask;
_ready1 params [["_core1", false], ["_checks1", false], ["_radio", ""], ["_jip1", false], ["_fps1", 0]];
_radio1 = _radio;
["E01", _core1 && { _checks1 } && { _radio1 isNotEqualTo "" }, format ["client 1 ready | ACRE2 running %1, start checks done %2, radio '%3', %4 fps", _core1, _checks1, _radio1, _fps1]] call _fnc_check;

// only these stages, several in one round are possible: tools\mptest-local.ps1 -RelayCase, -RelayChain, -TunedRelay
private _relayCase = "relay case" in (loadFile "scenario.txt");
private _rounds = ["relay chain", "tuned relay"] select { _x in (loadFile "scenario.txt") };
private _all = !_relayCase && { _rounds isEqualTo [] };
private _withChain = _all || { "relay chain" in _rounds };
private _withTuned = _all || { "tuned relay" in _rounds };
private _fnc_rounds = {
    if ( "relay chain" in _rounds ) then { "main" call mptest_fnc_scenarioChain };
    if ( "tuned relay" in _rounds ) then { "main" call mptest_fnc_scenarioTuned };
};
// the reason when it ends early
private _fnc_casePart = {
    private _reason = "";
    try { _this call mptest_fnc_scenarioCase } catch { _reason = _exception };
    if ( _reason isNotEqualTo "" ) then { ["R06", false, format ["relay case, the round ended early: %1", _reason]] call _fnc_check };
    _reason isEqualTo ""
};
if ( _relayCase && { !("before" call _fnc_casePart) } ) exitWith { "DONE" call _fnc_runner };

// ---------------------------------------------------------------- R01 join in progress, with a relay switched off before
private _idMedium = relay_medium call _fnc_idOf;
private _idLarge = relay_large call _fnc_idOf;
[_player1, "switchRelay", [relay_large, false]] call _fnc_ask;
// and the rack radio of the other one
private _rackRadio = ([_player1 call _fnc_relays, _idMedium] call _fnc_relayOf) param [4, []] param [0, ""];
[_player1, "rackPower", [_rackRadio, 0]] call _fnc_ask;
uiSleep 3;
private _list1 = _player1 call _fnc_relays;

// an answer to a task before client 2 is there
private _fnc_taskOf = { // [unit, test id] -> [state, answers]
    params ["_unit", "_id"];
    private _tasks = ([_unit, "tasks"] call _fnc_ask) param [0, []];
    (_tasks param [_tasks findIf { (_x select 0) isEqualTo _id }, []]) select [1, 2]
};
[_player1, "answerTask", ["L01", "skip"]] call _fnc_ask;
uiSleep 3;
private _task1 = [_player1, "L01"] call _fnc_taskOf;
["E01", (_task1 param [0, ""]) isEqualTo "CANCELED", format ["task skipped | L01 on client 1: %1", _task1]] call _fnc_check;

// language tags in the Zeus view: only with tools\mptest-local.ps1 -ZeusView
private _zeusView = "zeus view" in (loadFile "scenario.txt");
if ( _zeusView ) then { "before" call mptest_fnc_scenarioZeus };

// a chain of relays that is there before client 2 joins
// (the Tuned stage needs its places)
if ( _withChain || _withTuned ) then { "before" call mptest_fnc_scenarioChain };
// and a Tuned relay on another channel
if ( _withTuned ) then { "before" call mptest_fnc_scenarioTuned };

"START client2" call _fnc_runner;
if !( [{ count ([] call CBA_fnc_players) >= 2 }, 240] call _fnc_waitFor ) exitWith {
    ["E01", false, "second client joined | not within 240 s"] call _fnc_check;
    "DONE" call _fnc_runner;
};
_player2 = (([] call CBA_fnc_players) - [_player1]) select 0;
mptest_scenarioUnits set [1, _player2];
[_player2] call _fnc_clientUp;
private _ready2 = [_player2, "ready", [_player2 call _fnc_speakerId], 350] call _fnc_ask;
_ready2 params [["_core2", false], ["_checks2", false], ["_radio", ""], ["_jip2", false], ["_fps2", 0]];
_radio2 = _radio;
["E01", _core2 && { _checks2 } && { _radio2 isNotEqualTo "" }, format ["client 2 ready | ACRE2 running %1, start checks done %2, radio '%3', %4 fps", _core2, _checks2, _radio2, _fps2]] call _fnc_check;

if ( _zeusView ) then { "join" call mptest_fnc_scenarioZeus };
if ( _withChain || _withTuned ) then {
    // a connected relay case isn't part of these checks
    private _connectedCase = (missionNamespace getVariable ["mptest_caseBefore", []]) param [0, objNull];
    [_connectedCase, false] call acrex_relay_fnc_setRelayActive;
    "join" call mptest_fnc_scenarioChain;
    if ( _withTuned ) then { "join" call mptest_fnc_scenarioTuned };
    [_connectedCase, true] call acrex_relay_fnc_setRelayActive;
    uiSleep 3;
};

if ( _rounds isNotEqualTo [] && { !_relayCase } ) exitWith {
    call _fnc_rounds;
    "DONE" call _fnc_runner;
};

private _task2 = [_player2, "L01"] call _fnc_taskOf;
["E01", (_task2 param [0, ""]) isEqualTo "CANCELED", format ["task state for the late joiner | L01 skipped before the join, client 2: %1", _task2]] call _fnc_check;

// client 2 says it works, so L01 is open again for both (its steps aren't done); B01 doesn't work
[_player2, "answerTask", ["L01", "works"]] call _fnc_ask;
[_player1, "answerTask", ["B01", "broken"]] call _fnc_ask;
uiSleep 3;
private _taskStates = [_player1, _player2] apply { [[_x, "L01"] call _fnc_taskOf, [_x, "B01"] call _fnc_taskOf] };
["E01", _taskStates findIf { !(((_x select 0) param [0, ""]) in ["CREATED", "ASSIGNED"]) || { ((_x select 1) param [0, ""]) isNotEqualTo "FAILED" } } == -1,
    format ["task states on both clients | [L01, B01] client 1 %1, client 2 %2", _taskStates select 0, _taskStates select 1]] call _fnc_check;

private _list2 = _player2 call _fnc_relays;
private _fnc_state = { _this apply { _x select [0, 4] } };
["R01", _jip2 && { _list2 isNotEqualTo [] } && { (_list1 call _fnc_state) isEqualTo (_list2 call _fnc_state) } && { ([_list2, _idLarge] call _fnc_relayOf) param [2, true] isEqualTo false },
    format ["late joiner sees the list and its state | joined in progress %1, large relay off before the join; client 1 %2, client 2 %3", _jip2, _list1 call _fnc_state, _list2 call _fnc_state]] call _fnc_check;

private _mediums = [_list1, _list2] apply { [_x, _idMedium] call _fnc_relayOf };
["R01", _mediums findIf { (_x param [5, []]) isNotEqualTo [0] || { _x param [7, true] } } == -1, format ["late joiner sees the rack radio switched off | radio '%1', [radio on, relay usable] client 1 and 2 %2",
    _rackRadio, _mediums apply { [_x param [5, "?"], _x param [7, "?"]] }]] call _fnc_check;
[_player2, "rackPower", [_rackRadio, 1]] call _fnc_ask;

// ---------------------------------------------------------------- R02 the same rack radios
private _fnc_radios = { _this apply { [_x select 0, _x select 4] } };
private _radios1 = _list1 call _fnc_radios;
private _radios2 = _list2 call _fnc_radios;
["R02", _radios1 isEqualTo _radios2 && { count ([_list2, _idMedium] call _fnc_relayOf param [4, []]) == 1 } && { count ([_list2, _idLarge] call _fnc_relayOf param [4, []]) == count getArray (configOf relay_large >> "acrex_relay_racks") },
    format ["same rack radio IDs on both clients | client 1 %1, client 2 %2", _radios1, _radios2]] call _fnc_check;

// nothing left in ACRE2's queue on either client, so nothing from before counts
private _fnc_emptyQueues = {
    private _keys = [_player1, _player2] apply { [_x, "idle", [120]] call _fnc_send };
    _keys apply { [_x, 150] call _fnc_answer }
};

// the same three paths several times in the session: does ACRE2 get slower, or are the points slow?
private _fnc_pathTime = {
    params ["_when", "_relay"];
    private _empty = call _fnc_emptyQueues;
    private _times = [_player1, "pathTime", [_relay, _radio1] + SLOW_POINTS, 200] call _fnc_ask;
    ["R08", "INFO", format ["2P signal calculation time, %1 | A -> B, A -> relay, relay -> B [dBm, ms]: %2, queue before [empty, s, ms of the test requests] per client %3", _when, _times param [0, []], _empty]] call mptest_fnc_log;
};
["at the start", relay_medium] call _fnc_pathTime;

// the checks of single relays expect one relay ID
private _maxRelays = acrex_relay_set_maxRelays;
["acrex_relay_set_maxRelays", 1, 0, "server"] call CBA_settings_fnc_set;

// the relay case, then the other stages of the same round
if ( _relayCase ) exitWith {
    if ( "after" call _fnc_casePart ) then { ["R06", true, "relay case, the round went through to its end"] call _fnc_check };
    if ( _rounds isNotEqualTo [] ) then {
        ["acrex_relay_set_maxRelays", _maxRelays max 3, 0, "server"] call CBA_settings_fnc_set;
        // the case stage switched it off
        [_player1, "switchRelay", [relay_medium, true]] call _fnc_ask;
        call _fnc_rounds;
    };
    "DONE" call _fnc_runner;
};

// ---------------------------------------------------------------- R03 direct reference: 200 m apart, no relay on
[_player1, "switchRelay", [relay_medium, false]] call _fnc_ask;
private _positions = createHashMapFromArray (mptest_points apply { [_x select 0, _x select 2] });
private _base = _positions get "base";
[_player1, "teleport", [_base]] call _fnc_ask;
[_player2, "teleport", [_base vectorAdd [0, 200, 0]]] call _fnc_ask;
uiSleep 3;

private _direct = [];
for "_i" from 1 to 5 do {
    _direct pushBack ([_player1, _player2] call _fnc_transmit);
    uiSleep 4;
};
private _directTimes = _direct apply { _x select 0 };
["R03", _directTimes findIf { _x < 0 } == -1, format ["direct reference (200 m, relays off) | audible after %1 ms, best quality %2, %3 fps", _directTimes, _direct apply { _x select 1 }, _direct select 0 select 5]] call _fnc_check;

// ---------------------------------------------------------------- R03 points where ACRE2 needs seconds for the direct signal
// does the relay come in late or never, and does the call hold? Only with tools\mptest-local.ps1 -SlowPoints
private _slowPoints = "slow points" in (loadFile "scenario.txt");
private _fnc_slowRound = {
    params ["_when", "_relay"];
    SLOW_POINTS params ["_a", "_b"];
    [_player1, "teleport", [_a]] call _fnc_ask;
    [_player2, "teleport", [_b]] call _fnc_ask;
    [_player2, "switchRelay", [_relay, true]] call _fnc_ask;
    uiSleep 5;

    {
        _x params ["_name", "_from", "_to"];
        private _empty = call _fnc_emptyQueues;
        ([_from, _to, 15, true] call _fnc_transmit) params ["", "_best", "", "_used", "", "", "_course", "_firstRelay", "_lastRelay", "", "", "_compare", ["_load", []], "", ["_gaps", []], ["_direct", []], ["_estimate", []], ["_third", []], ["_model", []]];
        ["R03", _firstRelay >= 0 && { _firstRelay < 2000 } && { _gaps isEqualTo [] }, format ["slow points, %1, %2, 15 s | over the relay from %3 to %4 ms (limit 2000), gaps [ms, length] %5, best quality %6, relay '%7', direct requests [ms, length, dBm] %8, [most open relay requests, longest one in ms] %9",
            _when, _name, _firstRelay, _lastRelay, _gaps, _best, _used, _direct, _load]] call _fnc_check;
        ["R03", "INFO", format ["2P slow points, %1, %2 | queue before %3, direct path asked %4 times meanwhile, the longest %5 ms (-1: still running at the end), estimate [frames without, no contact, contact, [[ms, dBm], ...]] %6, a third signal waited [ms, length in ms] %7, [radio, direct, with relays] %8, [signal model, rejected relays] %10, course %9", _when, _name, _empty,
            count _direct, [selectMax (_direct apply { _x select 1 }), -1] select (_direct findIf { (_x select 1) < 0 } != -1 || { _direct isEqualTo [] }), _estimate, _third, _compare, _course, _model]] call mptest_fnc_log;
    } forEach [["1->2", _player1, _player2], ["2->1", _player2, _player1]];

    // client 2 moves while it listens: after 50 m the relay addon asks for the direct signal again sooner
    call _fnc_emptyQueues;
    private _path = [_player2, "movePath", [_relay, _radio2, _b, MOVE_SPEED * MOVE_TIME], 120] call _fnc_ask;
    _path params [["_end", []], ["_weakest", -1000], ["_limit", 0]];
    if ( _end isEqualTo [] || { _weakest < _limit + 10 } ) then {
        ["R03", "INFO", format ["2P slow points, %1, client 2 moving | not tested: no way within reach of the relay, [end, weakest dBm, limit dBm, [[bearing, weakest dBm], ...]] %2", _when, _path]] call mptest_fnc_log;
    } else {
        private _from = MOVE_START * 1000;
        private _to = _from + MOVE_TIME * 1000;
        private _seconds = MOVE_START + MOVE_TIME + 7;
        private _key = [_player2, "listen", [_player1 call _fnc_speakerId, _player1, _radio1, _seconds, objNull, [_b, _end, _from, _to]]] call _fnc_send;
        ([_key, _seconds + 20] call _fnc_answer) params ["", ["_best", 0], "", ["_used", ""], "", ["_fps", 0], ["_course", []], ["_firstRelay", -1], ["_lastRelay", -1], "", "", "", ["_load", []], "", ["_gaps", []], ["_direct", []], ["_estimate", [0, 0, 0, []]], "", ["_model", [-1, []]]];
        // the call has to hold while a slow request runs, or the relay addon's quick estimate holds the slow request back:
        // no request was running during the movement, and every frame had a fresh estimate without direct contact, with LOS Multipath.
        // With neither this proves nothing
        private _slow = _direct select { ((_x select 1) < 0 || { (_x select 1) > 1000 }) && { (_x select 0) < _to } && { (_x select 1) < 0 || { (_x select 0) + (_x select 1) > _from } } };
        private _during = _direct select { (_x select 0) < _to && { (_x select 1) < 0 || { (_x select 0) + (_x select 1) > _from } } };
        private _heldBack = (_model select 0) == 2 && { _during isEqualTo [] } && { (_estimate select 0) == 0 } && { (_estimate select 1) > 0 } && { (_estimate select 2) == 0 };
        // does the relay come back only when a direct request gets its answer?
        private _gapList = _gaps apply {
            _x params ["_gapFrom", "_gapLength"];
            private _gapTo = _gapFrom + _gapLength;
            private _answers = (_direct select { (_x select 1) >= 0 && { (_x select 0) + (_x select 1) <= _gapTo } }) apply { [(_x select 0) + (_x select 1), _x select 1] };
            _answers sort false;
            (_answers param [0, [-1, -1]]) params ["_answered", "_took"];
            [_gapFrom, _gapLength, [_gapTo - _answered, -1] select (_answered < 0), _took]
        };
        ["R03", "INFO", format ["2P slow points, %1, client 2 moving, gaps | longest %2 ms, %3 gaps [from ms, length, ms from the last direct answer to the end of the gap, how long that request took] %4; %5 direct requests, the longest %6 ms", _when,
            selectMax ([0] + (_gaps apply { _x select 1 })), count _gaps, _gapList, count _direct, selectMax ([0] + (_direct apply { _x select 1 }))]] call mptest_fnc_log;
        private _proof = ["nothing, so not proven", "the estimate held the slow request back", "held during a slow request"] select ([[0, 1] select _heldBack, 2] select (_slow isNotEqualTo []));
        private _held = _firstRelay >= 0 && { _firstRelay < _from } && { _gaps isEqualTo [] };
        ["R03", [["FAIL", "PASS"] select _held, "INFO"] select (_held && { _slow isEqualTo [] } && { !_heldBack }), format ["2P slow points, %1, client 2 moving %2 m at %3 m/s from %4 to %5 ms | over the relay from %6 to %7 ms, gaps [ms, length] %8, shown by: %9, direct requests [ms, length, dBm] %10, estimate while moving [frames without, no contact, contact, [[ms, dBm], ...]] %11, %12",
            _when, MOVE_SPEED * MOVE_TIME, MOVE_SPEED, _from, _to, _firstRelay, _lastRelay, _gaps, _proof, _direct, _estimate,
            format ["best quality %1, relay '%2', [most open relay requests, longest one in ms] %3, %4 fps, way %5, [signal model, rejected relays] %7, course %6", _best, _used, _load, _fps, _path, _course, _model]]] call _fnc_result;
    };
    [_player1, "switchRelay", [_relay, false]] call _fnc_ask;
    call _fnc_emptyQueues;
};
// ---------------------------------------------------------------- B01 voice volume after a respawn: client 2 sets it once and only talks after the respawn
private _fnc_goTo = { { [[_player1, _player2] select _forEachIndex, "teleport", [_x]] call _fnc_ask } forEach _this; uiSleep 3 };
private _fnc_voiceRound = {
    private _fnc_bubble = { // [volume client 1 knows, size of the bubble or -1, distance, the speaker's body is alive]
        [_base, _base vectorAdd [0, 5, 0]] call _fnc_goTo;
        ([_player1, "bubble", [_player2]] call _fnc_ask) params [["_volume", -1], ["_size", -1], ["_distance", -1]];
        [_volume, _size, _distance, alive _player2]
    };
    [_player2, "voice", [0.7]] call _fnc_ask;
    private _normal = call _fnc_bubble;
    [_player2, "voice", [1.3]] call _fnc_ask;
    private _shout = call _fnc_bubble;
    private _taskBefore = [_player2, "B01"] call _fnc_taskOf;
    mptest_plannedDeath = true;
    private _newUnit = ([_player2, "respawn", [], 60] call _fnc_ask) param [0, objNull];
    mptest_plannedDeath = false;
    if ( isNull _newUnit ) then {
        ["B01", false, "voice volume after a respawn | client 2 did not respawn"] call _fnc_check;
    } else {
        private _after = call _fnc_bubble;
        // the new unit gets new tasks: a decided one must not be open again
        private _taskAfter = [_player2, "B01"] call _fnc_taskOf;
        ["E01", (_taskBefore param [0, ""]) isEqualTo "FAILED" && { _taskAfter isEqualTo _taskBefore },
            format ["task state after a respawn | B01 on client 2: before %1, after %2", _taskBefore, _taskAfter]] call _fnc_check;
        // the size depends on the distance too: all three from the living player at the same distance
        private _comparable = [_normal, _shout, _after] findIf { !(_x select 3) || { abs ((_x select 2) - (_after select 2)) > 0.2 } } == -1;
        ["B01", _comparable && { (_normal select 1) > 0 } && { (_shout select 1) > (_normal select 1) } && { abs ((_after select 1) - (_shout select 1)) < 0.01 },
            format ["voice volume after a respawn | [volume, size of the bubble, distance, alive] on client 1: normal %1, shouting %2, shouting after the respawn %3", _normal, _shout, _after]] call _fnc_check;
    };
    [_player2, "voice", [0.7]] call _fnc_ask;
};

// ---------------------------------------------------------------- R03 a listener with a new radio at the slow points
// a round of its own: only with tools\mptest-local.ps1 -RespawnCheck, and nothing else after it
#define NEW_RADIO_LIMIT 1000

if ( "respawn check" in (loadFile "scenario.txt") ) exitWith {
    // a planned respawn with nothing else around it: proves that the scenario finds the new unit and its radio
    private _oldUnit = _player2;
    call _fnc_voiceRound;
    if ( _player2 isEqualTo _oldUnit || { !alive _player2 } || { _radio2 isEqualTo "" } ) exitWith {
        ["R03", "FAIL", "2P new radio | stopped: the scenario has no new unit or no radio for client 2 after the planned respawn"] call mptest_fnc_log;
        "DONE" call _fnc_runner;
    };

    // many position changes first: they make ACRE2 slow
    ["before the new radios", relay_medium] call _fnc_slowRound;
    ["before the new radios", relay_medium] call _fnc_pathTime;

    SLOW_POINTS params ["_a", "_b"];
    private _relayId = relay_medium call _fnc_idOf;
    [_player1, "teleport", [_a]] call _fnc_ask;
    [_player1, "switchRelay", [relay_medium, true]] call _fnc_ask;
    mptest_plannedDeath = true;
    private _markers = ["respawn_west", "respawn_east"] apply { [_x, markerPos _x] };
    private _summary = [];

    {
        _x params ["_name", "_mode", "_running", "_atBase"];
        private _valid = 0;
        private _verdicts = [];
        // a run that isn't valid is repeated
        for "_run" from 1 to 5 do {
            if ( _valid >= 3 ) then { break };
            { (_x select 0) setMarkerPos ([_b, _x select 1] select _atBase) } forEach _markers;
            [_player2, "teleport", [_b]] call _fnc_ask;
            private _empty = call _fnc_emptyQueues;
            private _arguments = [_mode, _running, [[], _b] select _atBase, _player1 call _fnc_speakerId, _player1, _radio1, _relayId, 12, _player2 call _fnc_speakerId];
            ([_player2, "respawnListen", _arguments, 90] call _fnc_ask) params [["_delay", -1], ["_ok", false], ["_events", []], ["_requests", []], ["_legs", []], ["_contacts", []], ["_gaps", []], ["_fps", 0], ["_rejectedAtT0", []]];

            // until the relay was heard, or the whole time
            private _until = [_delay, 1e6] select (_delay < 0);
            private _sentBefore = _requests select { (_x select 0) >= 0 && { (_x select 0) < _until } };
            private _openAtT0 = _requests select { (_x select 0) < 0 && { (_x select 6) < 0 || { (_x select 0) + (_x select 6) > 0 } } };
            // the first request per leg, also from before t0: [ms sent, ms answered]. The relay addon waits for both relay
            // estimates before it asks for the legs, and they go through the same queue: late legs behind them are no fault
            private _firstSent = createHashMap;
            { if !( (_x select 2) in _firstSent ) then { _firstSent set [_x select 2, [_x select 0, [_x select 1, 1e6] select ((_x select 1) isEqualTo "open")]] } } forEach _legs;
            private _keysLegs = (keys _firstSent) select { !("estimate" in _x) };
            private _keysEstimates = (keys _firstSent) select { _x isEqualTo format ["estimate_%1_%2", _radio1, _relayId] || { (_x find format ["estimate_%1_", _relayId]) == 0 } };
            private _estimatesSent = selectMax ([0] + (_keysEstimates apply { (_firstSent get _x) select 0 }));
            private _estimatesAnswered = selectMax ([0] + (_keysEstimates apply { (_firstSent get _x) select 1 }));
            // no leg asked for at all: only a fault when the estimates are there
            private _legsSent = if ( _keysLegs isEqualTo [] ) then { 1e6 } else { selectMax (_keysLegs apply { (_firstSent get _x) select 0 }) };
            private _legsLate = _estimatesSent > NEW_RADIO_LIMIT / 2 || { _estimatesAnswered < 1e6 && { _legsSent - _estimatesAnswered > NEW_RADIO_LIMIT / 2 } };
            private _verdict = call {
                if ( !_ok ) exitWith { "NOT VALID: no contact by the relay estimates, or the player died again" };
                if ( _delay >= 0 && { _delay <= NEW_RADIO_LIMIT } ) exitWith { "PASS" };
                if ( _sentBefore isNotEqualTo [] ) exitWith { "FAIL: direct request sent before the relay was heard" };
                if ( _openAtT0 isNotEqualTo [] ) exitWith { "KNOWN LIMIT: a direct request was already running at t0" };
                if ( _legsLate ) exitWith { "FAIL: the relay addon sent its estimates or legs late" };
                "KNOWN LIMIT: the relay addon's requests took that long in ACRE2"
            };
            if ( _ok ) then { _valid = _valid + 1 };
            _verdicts pushBack [(_verdict splitString ":") select 0, _delay];
            private _status = ["INFO", (_verdict splitString ":") select 0] select (_verdict select [0, 4] in ["PASS", "FAIL"]);

            private _title = format ["2P new radio, %1, run %2", _name, _run];
            ["R03", _status, format ["%1 | %2 | over the relay %3 ms after t0 (limit %4, -1: never), gaps afterwards [ms, length] %5, %6 direct requests, the longest %7 ms, %8 fps", _title, _verdict,
                _delay, NEW_RADIO_LIMIT, _gaps, count _requests, selectMax ([0] + (_requests apply { _x select 6 })), _fps]] call mptest_fnc_log;
            ["R03", "INFO", format ["%1, course in ms after t0 | events %2, heard [ms, quality, dBm, relay] %3, rejected relays at t0 %4, queue before %5", _title, _events, _contacts, _rejectedAtT0, _empty]] call mptest_fnc_log;
            {
                _x params ["_ms", "_rx", "_alive", "_pos", "_estimates", "_rejected", "_took", "_dBm"];
                ["R03", "INFO", format ["%1, direct request at %2 ms | answered after %3 ms (-1: not yet) with %4 dBm, %5 -> %6, listener alive %7 at %8, estimates [dBm, waiting, s old] transmitter -> relay %9, relay -> listener %10, direct %11, rejected relays %12", _title,
                    _ms, _took, _dBm, _radio1, _rx, _alive, _pos, _estimates select 0, _estimates select 1, _estimates select 2, _rejected]] call mptest_fnc_log;
            } forEach (_requests select [0, 25]);
            // a line of the log has a limited length
            for "_i" from 0 to (count _legs - 1) step 10 do {
                ["R03", "INFO", format ["%1, relay requests [ms sent, ms answered, leg, dBm] | %2", _title, _legs select [_i, 10]]] call mptest_fnc_log;
            };
        };
        _summary pushBack [_name, _verdicts];
        if ( _valid < 3 ) then { ["R03", "FAIL", format ["2P new radio, %1 | only %2 valid runs of 3", _name, _valid]] call mptest_fnc_log };
    } forEach [
        // name, what happens, the other one transmits the whole time, respawn at the base and teleport
        ["respawn at the slow point, then listen", "respawn", false, false],
        ["respawn at the base, teleport, then listen", "respawn", false, true],
        ["only a new PRC-152, then listen", "radio", false, false],
        ["respawn at the slow point while listening", "respawn", true, false],
        ["respawn at the base while listening, teleport", "respawn", true, true]
    ];

    { (_x select 0) setMarkerPos (_x select 1) } forEach _markers;
    mptest_plannedDeath = false;
    ["after the new radios", relay_medium] call _fnc_pathTime;
    ["R03", "INFO", format ["2P new radio, summary | [case, [[verdict, ms], ...]] %1", _summary]] call mptest_fnc_log;
    "DONE" call _fnc_runner;
};

if ( _slowPoints ) then { ["early", relay_medium] call _fnc_slowRound };

// ---------------------------------------------------------------- R03 out of direct range, over one relay at a time
private _fnc_bothWays = { [[_player1, _player2] call _fnc_transmit, [_player2, _player1] call _fnc_transmit] };

// [both directions audible, neither audible, text, relay used per direction]
private _fnc_reach = {
    private _pair = call _fnc_bothWays;
    private _quality = _pair apply { _x select 1 };
    private _late = _pair apply { _x param [13, 0] };

    // [radio, direct, with relays] at the end of each transmission, and how the quality changed
    private _same = _pair apply { _x param [11, []] };
    private _worse = _same findIf { _x findIf { ((_x select 2) select 0) < ((_x select 1) select 0) } != -1 } != -1;
    ["R03", ["INFO", "FAIL"] select _worse, format ["2P same frame, same arguments | a relay makes the direct signal worse: %1, [radio, direct, with relays] 1->2 %2, 2->1 %3; course [ms, quality, dBm, relay] %4",
        _worse, _same select 0, _same select 1, _pair apply { _x select 6 }]] call _fnc_result;
    [
        _quality findIf { _x <= 0 } == -1,
        _late findIf { _x > 0 } == -1,
        format ["quality 1->2 %1, 2->1 %2 (after the first second %5), relay used '%3' / '%4'", _quality select 0, _quality select 1, _pair select 0 select 3, _pair select 1 select 3, _late],
        _pair apply { _x select 3 }
    ]
};

// first the proof that the points have no direct contact, then only this relay on; the medium one stays on for the rest
private _reach = [false, false, ""];
{
    _x params ["_key", "_relay", "_id"];
    private _far = [_player1, "farPair", [_relay, mptest_candidates getOrDefault [_key, []], _radio1], 300] call _fnc_ask;
    // no such points on this map: that says nothing about the relay
    private _tested = _far isNotEqualTo [];
    private _fnc_judge = [{ ["R03", "INFO", "2P not tested, no points out of direct range | " + (_this select 2)] call mptest_fnc_log }, _fnc_check] select _tested;
    ["R03", true, format ["%1: test points out of direct range | [A, B, direct dBm, A to relay, relay to B, limit dBm, pairs calculated, ms per path] %2", _key, _far]] call _fnc_judge;

    _far params [["_posA", _positions get (_key + "_a")], ["_posB", _positions get (_key + "_b")]];
    [_player1, "teleport", [_posA]] call _fnc_ask;
    [_player2, "teleport", [_posB]] call _fnc_ask;
    // longer than ACRE2 needs for answers that are still on their way
    uiSleep 8;

    _reach = call _fnc_reach;
    private _silent = _reach select 1;
    ["R03", _silent, format ["%1: no contact without a relay | %2 m apart: %3", _key, round (_posA distance2D _posB), _reach select 2]] call _fnc_judge;

    [_player2, "switchRelay", [_relay, true]] call _fnc_ask;
    uiSleep 3;
    _reach = call _fnc_reach;
    ["R03", _silent && { _reach select 0 } && { (_reach select 3) isEqualTo [_id, _id] }, format ["%1: contact only over the relay | silent before: %2, relay %3 on: %4", _key, _silent, _id, _reach select 2]] call _fnc_judge;

    if ( _key isEqualTo "large" ) then { [_player1, "switchRelay", [_relay, false]] call _fnc_ask };
} forEach [
    ["large", relay_large, _idLarge],
    ["medium", relay_medium, _idMedium]
];

// the start of a transmission: after a pause (leg values older than 2 s are dropped) and right after the last one
{
    _x params ["_name", "_pause", "_count", "_from", "_to"];
    uiSleep 5;
    private _rounds = [];
    for "_i" from 1 to _count do {
        _rounds pushBack ([_from, _to] call _fnc_transmit);
        uiSleep _pause;
    };
    // until the relay carries the signal, not a weak direct one before it
    private _times = _rounds apply { _x select 7 };
    private _medianDirect = [_directTimes] call _fnc_median;
    private _extra = ([_times] call _fnc_median) - _medianDirect;
    ["R03", _times findIf { _x < 0 } == -1 && { _extra <= MAX_EXTRA_DELAY }, format ["start of a transmission, %1 | over the relay after %2 ms, direct %3 ms: median %4 ms later (limit %5), %6 fps",
        _name, _times, _directTimes, _extra, MAX_EXTRA_DELAY, _rounds select 0 select 5]] call _fnc_check;
    ["R03", "INFO", format ["2P course of the first transmission, %1 | [ms, quality, dBm, relay] %2", _name, _rounds select 0 select 6]] call mptest_fnc_log;
} forEach [
    ["1->2 after 5 s pause", 5, 6, _player1, _player2],
    ["2->1 after 5 s pause", 5, 6, _player2, _player1],
    ["1->2 after 1 s pause", 1, 5, _player1, _player2]
];

// ---------------------------------------------------------------- R04 rack radio off and on, by player 1
[_player1, "rackPower", [_rackRadio, 0]] call _fnc_ask;
uiSleep 3;
private _usable = [_player1, _player2] apply { ([_x call _fnc_relays, _idMedium] call _fnc_relayOf) param [7, true] };
_reach = call _fnc_reach;
["R04", _rackRadio isNotEqualTo "" && { _usable isEqualTo [false, false] } && { _reach select 1 }, format ["rack radio off stops the relay for both | radio '%1', relay usable on client 1 / 2: %2, %3", _rackRadio, _usable, _reach select 2]] call _fnc_check;

[_player2, "rackPower", [_rackRadio, 1]] call _fnc_ask;
uiSleep 3;
_reach = call _fnc_reach;
["R04", _reach select 0, format ["rack radio on again (by the other player) | %1", _reach select 2]] call _fnc_check;

// ---------------------------------------------------------------- R05 / R06 destroy a tower during a transmission
private _fnc_destroyTower = {
    params ["_test", "_name", "_tower", "_by"];
    private _id = _tower call _fnc_idOf;

    private _seconds = 12;
    private _key = [_player2, "listen", [_player1 call _fnc_speakerId, _player1, _radio1, _seconds, _tower]] call _fnc_send;
    uiSleep 5;
    [_by, "destroy", [_tower]] call _fnc_ask;
    private _answer = [_key, _seconds + 20] call _fnc_answer;
    _answer params [["_first", -1], ["_best", 0], ["_last", -1], ["_used", ""], ["_dead", -1], "", "", ["_firstRelay", -1], ["_lastRelay", -1], ["_before", []], ["_after", []]];
    [_test, _firstRelay >= 0 && { _dead > _firstRelay } && { _last - _dead < 1000 } && { _lastRelay - _dead < 1000 }, format ["%1 destroyed during a transmission | audible from %2 to %3 ms, over a relay from %4 to %5 ms, tower dead on the listener at %6 ms, [ms, quality, dBm, relay] before %7, after %8",
        _name, _first, _last, _firstRelay, _lastRelay, _dead, _before, _after]] call _fnc_check;

    uiSleep 3;
    private _states = [_player1, _player2] apply { [_x call _fnc_relays, _id] call _fnc_relayOf };
    private _reach = call _fnc_reach;
    [_test, _states findIf { (_x param [3, false]) || { _x param [6, false] } || { _x param [7, false] } } == -1 && { _reach select 1 },
        format ["%1 destroyed: off for both | [alive, terminal, usable] client 1 and 2 %2, %3", _name,
            _states apply { [_x param [3, "?"], _x param [6, "?"], _x param [7, "?"]] }, _reach select 2]] call _fnc_check;
};
["R05", "placed tower", relay_medium, _player2] call _fnc_destroyTower;

// ---------------------------------------------------------------- R06 a tower created by a client, as Zeus does
private _posZeus = (getPosATL relay_medium) vectorAdd [10, 0, 0];
_posZeus set [2, 0];
private _tower = ([_player2, "place", ["acrex_relay_medium", _posZeus]] call _fnc_ask) param [0, objNull];
private _towerReady = [{ count (_player1 call _fnc_relays param [2, []] param [4, []]) == 1 && { count (_player2 call _fnc_relays param [2, []] param [4, []]) == 1 } }, 90] call _fnc_waitFor;
private _idTower = _tower call _fnc_idOf;
private _towerStates = [_player1, _player2] apply { [_x call _fnc_relays, _idTower] call _fnc_relayOf };
["R06", !isNull _tower && { _towerReady } && { _towerStates select 0 isEqualTo (_towerStates select 1) },
    format ["tower created by a client (Zeus) | owner %1, relay id %2, client 1 %3, client 2 %4", owner _tower, _idTower, _towerStates select 0, _towerStates select 1]] call _fnc_check;

// its rack radio has the default preset: the relay forwards every frequency
_reach = call _fnc_reach;
["R06", _reach select 0, format ["contact over the Zeus tower | %1", _reach select 2]] call _fnc_check;
["R06", "Zeus tower", _tower, _player1] call _fnc_destroyTower;

[_player2, "delete", [_tower]] call _fnc_ask;
uiSleep 4;
private _left = [_player1, _player2] apply { (_x call _fnc_relays) apply { _x select 0 } };
["R06", _left findIf { _idTower in _x || { count _x != 2 } } == -1, format ["deleted Zeus tower leaves the list | relay ids client 1 %1, client 2 %2", _left select 0, _left select 1]] call _fnc_check;

// the medium tower is destroyed by now: another one at its place, so the last timings have the same paths as the first one
private _tower2 = ([_player2, "place", ["acrex_relay_medium", _posZeus vectorAdd [-10, 10, 0]]] call _fnc_ask) param [0, objNull];
private _idTower2 = -1;
[{ _idTower2 = _tower2 call _fnc_idOf; [_player1, _player2] findIf { !((([_x call _fnc_relays, _idTower2] call _fnc_relayOf) param [7, false])) } == -1 }, 90] call _fnc_waitFor;
["after the relay checks", _tower2] call _fnc_pathTime;
[_player1, "switchRelay", [_tower2, false]] call _fnc_ask;

// ---------------------------------------------------------------- R08 load: both transmit at once, without and with six relays
// with relay chains: the clients calculate the links between the new relays meanwhile
["acrex_relay_set_maxRelays", _maxRelays max 3, 0, "server"] call CBA_settings_fnc_set;
private _fnc_load = {
    params ["_name"];
    private _keys = [
        [_player2, "listen", [_player1 call _fnc_speakerId, _player1, _radio1, 8]] call _fnc_send,
        [_player1, "listen", [_player2 call _fnc_speakerId, _player2, _radio2, 8]] call _fnc_send
    ];
    private _answers = _keys apply { [_x, 30] call _fnc_answer };
    ["R08", "INFO", format ["2P load, %1 | %2 usable relays; per client: [first audible ms, best quality, over a relay from ms, fps, most open relay requests, longest request ms] %3", _name,
        { _x param [7, false] } count (_player1 call _fnc_relays), _answers apply { [_x param [0, -1], _x param [1, 0], _x param [7, -1], _x param [5, 0]] + (_x param [12, []]) }]] call mptest_fnc_log;
    uiSleep 4;
    _answers findIf { (_x param [1, 0]) <= 0 } == -1
};
private _farPositions = [_player1, _player2] apply { getPosATL _x };
private _nearPositions = [_base, _base vectorAdd [0, 200, 0]];

_nearPositions call _fnc_goTo;
private _loadOk = ["200 m apart, no relay"] call _fnc_load;

private _spots = mptest_candidates getOrDefault ["medium", []];
private _relays = [];
for "_i" from 0 to 5 do {
    private _spot = _spots select floor (_i * count _spots / 6);
    _relays pushBack (([_player2, "place", ["acrex_relay_medium", [_spot select 0, _spot select 1, 0]]] call _fnc_ask) param [0, objNull]);
};
private _allThere = [{ { (_x param [7, false]) && { (_x param [4, []]) isNotEqualTo [] } } count (_player1 call _fnc_relays) >= 6 }, 90] call _fnc_waitFor;
_loadOk = (["200 m apart, six relays"] call _fnc_load) && _loadOk;
_farPositions call _fnc_goTo;
["out of direct range, six relays"] call _fnc_load;
["R08", _allThere && _loadOk, format ["direct contact stays with six relays and both transmitting | six relays usable: %1, direct contact both ways without and with them: %2", _allThere, _loadOk]] call _fnc_check;
{ [_player2, "delete", [_x]] call _fnc_ask } forEach _relays;
["at the end", _tower2] call _fnc_pathTime;
if ( _slowPoints ) then { ["at the end", _tower2] call _fnc_slowRound };

// ---------------------------------------------------------------- R03 over several relays in a row
"main" call mptest_fnc_scenarioChain;
"main" call mptest_fnc_scenarioTuned;
["acrex_relay_set_maxRelays", _maxRelays, 0, "server"] call CBA_settings_fnc_set;

call _fnc_voiceRound;

// the speech bubble for pictures: near with a language the player speaks, farther away, near with an unknown one, and on client 2
{
    _x params ["_name", "_metres", "_languages", ["_listener", _player1], ["_speaker", _player2]];
    [_base, _base vectorAdd [0, _metres, 0]] call _fnc_goTo;
    ("PICTURE " + _name) call _fnc_runner;
    private _bubble = [_listener, "bubble", [_speaker, _languages, 6]] call _fnc_ask;
    ["B01", "INFO", format ["2P picture %1 | [volume, size of the bubble or -1, distance] %2", _name, _bubble]] call mptest_fnc_log;
} forEach [["bubble", 5, ["en", "ru"]], ["bubblefar", 15, ["en", "ru"]], ["bubbleunknown", 5, ["en"]], ["bubbleclient2", 5, ["en", "ru"], _player2, _player1]];

// the tasks as a player sees them, for pictures: each view stays for a few seconds
{
    _x params ["_name", "_id", "_inDiary"];
    [_player1, "showTask", [_id, _inDiary]] call _fnc_ask;
    ("PICTURE " + _name) call _fnc_runner;
    uiSleep 6;
} forEach [["tasklist", "", false], ["task", "R03", false], ["diary", "", true]];

if ( _zeusView ) then { "end" call mptest_fnc_scenarioZeus };

["E01", "INFO", format ["2P scenario done | %1 s, %2 players", round CBA_missionTime, count ([] call CBA_fnc_players)]] call mptest_fnc_log;
uiSleep 2;
"DONE" call _fnc_runner;
