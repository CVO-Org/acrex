/*
* Author: Zorn
* A short two-player round with only the named cases: tools\mptest-local.ps1 -Only slotlook,use, or only mptest_fnc_scenarioRacks (-Racks). Part of mptest_fnc_scenario and only
* called from there: uses its local functions and variables (_fnc_ask, _fnc_check, _player1, ...). No start checks, no towers, no
* speech; client 2 starts as soon as everything it has to find is there. All results are logged under R06.
*   slotlook - the mount in the slot of a relay case for a player who joined late, and for players who were far away when it changed
*   rackrelay - a rack as a relay without a ground spike, for a client far away and a late joiner (mptest_fnc_scenarioRackRelay), alone
*   caserest - of the long round with the relay case only the contact over it, two players at one case, and the AN/PRC-77 and SEM 70
*              (cases 4, 15 and 16 of mptest_fnc_scenarioCase), alone
*   station  - the desk station: late joiner, both use its radio, Relay Mode, the checks (mptest_fnc_scenarioStation)
*   zeusrack - the Zeus module for racks, client 2 is Zeus (mptest_fnc_scenarioZeusRack)
*   towerbox - a connector box on a tower (mptest_fnc_scenarioTowerBox); station, zeusrack and towerbox also together, without the others
*   use      - both players use the radio in an open relay case, with what ACRE2 says about it on both clients
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call mptest_fnc_scenarioOnly;
*
* Public: No
*/

private _options = loadFile "scenario.txt";
private _withSlotlook = "only slotlook" in _options;
private _withUse = "only use" in _options;

private _fnc_note = { ["R06", "INFO", "2P " + _this] call mptest_fnc_log };
private _fnc_verdict = { params ["_ok", "_text"]; ["R06", _ok, _text] call _fnc_check };
private _fnc_act = { // [unit, step, arguments ...] -> answer
    params ["_unit"];
    [_unit, "relayCase", _this select [1], 60] call _fnc_ask
};
private _fnc_join = { // number of the client -> its unit, objNull when it doesn't come
    private _known = [_player1, _player2];
    if !( [{ (([] call CBA_fnc_players) - _known) isNotEqualTo [] }, 180] call _fnc_waitFor ) exitWith { objNull };
    private _unit = (([] call CBA_fnc_players) - _known) select 0;
    mptest_scenarioUnits set [_this - 1, _unit];
    [_unit] call _fnc_clientUp;
    _unit
};

// the towers stand on their hills then
[{ !isNil "mptest_pairs" && { !isNull (missionNamespace getVariable ["relay_medium", objNull]) } }, 60] call _fnc_waitFor;
private _site = (getPosATL relay_medium) getPos [20, 90];
// [m east, m north] of the place
private _fnc_place = { params ["_x1", "_y1"]; [(_site select 0) + _x1, (_site select 1) + _y1, 0] };
private _fnc_missionCase = { // a case as from the mission, open, with a PRC-152
    private _new = objNull;
    isNil {
        _new = createVehicle ["acrex_relay_portable_deployed_olive", _this call _fnc_place, [], 0, "CAN_COLLIDE"];
        _new setVariable ["acrex_relay_portable_radio", "ACRE_PRC152", true];
        _new setVariable ["acrex_relay_portable_lidOpen", true, true];
    };
    _new
};
private _fnc_radioOf = { // the radio in a case, "" until it has its ID
    private _radio = ([_this] call acrex_racks_fnc_getRadios) param [0, ""];
    [_radio, ""] select !("_id_" in _radio)
};

"START client1" call _fnc_runner;
_player1 = 1 call _fnc_join;
if ( isNull _player1 ) exitWith { [false, "first client joined | not within 180 s"] call _fnc_verdict };

// ---------------------------------------------------------------- rounds of their own: Radio Station Racks (-Racks), a rack as a relay (-Only rackrelay)
private _parts = [["racks", "radio racks"], ["caserest", "only caserest"], ["rackrelay", "only rackrelay"], ["station", "only station"], ["zeusrack", "only zeusrack"], ["towerbox", "only towerbox"]] select { (_x select 1) in _options } apply { _x select 0 };
if ( _parts isNotEqualTo [] ) exitWith {
    private _failed = [];
    // one after the other; one that ends early doesn't stop the next one
    private _fnc_part = {
        private _phase = _this;
        {
            private _part = _x;
            if ( _part in _failed ) then { continue };
            try {
                _phase call (switch ( _part ) do {
                    case "caserest": { mptest_fnc_scenarioCase };
                    case "rackrelay": { mptest_fnc_scenarioRackRelay };
                    case "station": { mptest_fnc_scenarioStation };
                    case "zeusrack": { mptest_fnc_scenarioZeusRack };
                    case "towerbox": { mptest_fnc_scenarioTowerBox };
                    default { mptest_fnc_scenarioRacks };
                });
            } catch {
                _failed pushBack _part;
                [false, format ["%1 ended early: '%2'", _part, _exception]] call _fnc_verdict;
            };
        } forEach _parts;
        if ( count _failed == count _parts ) then { throw "no part left" };
    };
    private _reason = "";
    try {
        private _ready = [_player1, "ready", [_player1 call _fnc_speakerId], 120] call _fnc_ask;
        if !( _ready param [0, false] ) then { throw format ["ACRE2 doesn't run on client 1 | %1", _ready] };
        _radio1 = _ready param [2, ""];
        "before" call _fnc_part;
        "START client2" call _fnc_runner;
        _player2 = 2 call _fnc_join;
        if ( isNull _player2 ) then { throw "second client not there within 180 s" };
        _ready = [_player2, "ready", [_player2 call _fnc_speakerId], 120] call _fnc_ask;
        if !( _ready param [0, false] ) then { throw format ["ACRE2 doesn't run on client 2 | %1", _ready] };
        _radio2 = _ready param [2, ""];
        "after" call _fnc_part;
    } catch { _reason = _exception };
    [_reason isEqualTo "", format ["racks, the round went through to its end | ended early: '%1'", _reason]] call _fnc_verdict;
};

// ---------------------------------------------------------------- what client 2 has to find
private _mountCase = objNull;
if ( _withSlotlook ) then {
    _mountCase = [-6, 0] call _fnc_missionCase;
};
// its radio goes with it later, and ACRE2 gives the ID to the next one
private _goneCase = if ( _withUse ) then { [-6, 8] call _fnc_missionCase } else { objNull };

"START client2" call _fnc_runner;

// ---------------------------------------------------------------- while client 2 loads
private _ready1 = [_player1, "ready", [_player1 call _fnc_speakerId], 120] call _fnc_ask;
[_player1, "teleport", [[2, -2] call _fnc_place]] call _fnc_ask;
private _case = objNull;
private _radio = "";
private _fnc_deploy = {
    private _place = [0, 0] call _fnc_place;
    _place set [2, getTerrainHeightASL _place];
    _case = ([_player1, "deploy", _place] call _fnc_act) param [0, objNull];
    [{ [_case] call acrex_racks_fnc_isRack && { [_case] call acre_api_fnc_areVehicleRacksInitialized } }, 60] call _fnc_waitFor;
};
if ( _withUse ) then {
    call _fnc_deploy;
    _radio = ([_player1, "giveRadio"] call _fnc_act) param [0, ""];
};
if ( _withSlotlook ) then {
    private _there = [{ (_mountCase call _fnc_radioOf) isNotEqualTo "" }, 60] call _fnc_waitFor;
    private _late = count ([] call CBA_fnc_players) < 2;
    format ["only slotlook, the case has its radio %1, before client 2 joined %2 | client 1 ready %3", _there, _late, _ready1] call _fnc_note;
};

_player2 = 2 call _fnc_join;
if ( isNull _player2 ) exitWith { [false, "second client joined | not within 180 s"] call _fnc_verdict };
private _fnc_both = { [_player1, _player2] apply { [_x, "relayCase", _this] call _fnc_send } apply { [_x, 60] call _fnc_answer } };

// [radio according to the addon, according to the housing, radio models, local, [[mount, source phase, phase], ...], lid [source phase, phase]] on [server, client 1, client 2]
private _fnc_looks = { [["look2", _mountCase] call mptest_fnc_caseAct] + (["look2", _mountCase] call _fnc_both) };
private _fnc_case = {
    params ["_title", "_mount"];
    private _looks = call _fnc_looks;
    private _shown = _looks apply { ((_x param [4, []]) select { (_x select 1) == 0 && { (_x select 2) == 0 } }) apply { _x select 0 } };
    [_shown isEqualTo [[_mount], [_mount], [_mount]], format ["only slotlook, %1, every machine shows the mount '%2' | shown on [server, client 1, client 2] %3, %4", _title, _mount, _shown, _looks]] call _fnc_verdict;
};

// ---------------------------------------------------------------- mount
if ( _withSlotlook ) then { ["the relay case with a PRC-152, right after the join", "prc152"] call _fnc_case };

private _ready2 = [_player2, "ready", [_player2 call _fnc_speakerId], 120] call _fnc_ask;
format ["only, client 2 ready %1", _ready2] call _fnc_note;

if ( _withSlotlook ) then {
    [_player2, "teleport", [[-6, -2] call _fnc_place]] call _fnc_ask;
    private _mounted = _mountCase call _fnc_radioOf;
    ["the relay case with a PRC-152, client 2 ready", "prc152"] call _fnc_case;
    [_player2, "takeAt", _mountCase, _mounted, serverTime] call _fnc_act;
    uiSleep 3;
    ["client 2 has taken the radio out", "empty"] call _fnc_case;
    // and in again, by the late joiner
    [_player2, "mountAt", _mountCase, _mounted, serverTime] call _fnc_act;
    uiSleep 3;
    ["client 2 has put it in again", "prc152"] call _fnc_case;
    [_player2, "takeAt", _mountCase, _mounted, serverTime] call _fnc_act;
    uiSleep 3;
    ["and taken it out once more", "empty"] call _fnc_case;

    // both far beyond their view distance (6.6 km): the mount doesn't change there, whoever the player is
    // (2026-12-16, at 4 km and more). They have to see the right one when they come back
    { [_x, "teleport", [mptest_base]] call _fnc_ask } forEach [_player1, _player2];
    [_mountCase, 0, "ACRE_PRC152"] call acrex_racks_fnc_createRadio;
    ["acrex_relay_portable_setLid", [_mountCase, false]] call CBA_fnc_serverEvent;
    [{ (_mountCase call _fnc_radioOf) isNotEqualTo "" }, 30] call _fnc_waitFor;
    uiSleep 3;
    format ["only slotlook, a PRC-152 put in and the lid closed while both players are %1 m away | %2", [_player1, _player2] apply { round (_x distance _mountCase) }, call _fnc_looks] call _fnc_note;
    { [_x, "teleport", [[-6, -2 - _forEachIndex] call _fnc_place]] call _fnc_ask } forEach [_player1, _player2];
    uiSleep 1;
    ["both players are back", "prc152"] call _fnc_case;
    private _lids = (call _fnc_looks) apply { _x param [5, []] };
    [_lids isEqualTo [[0, 0], [0, 0], [0, 0]], format ["only slotlook, both players are back, the lid is closed on every machine | [source phase, phase], 0 is closed, on [server, client 1, client 2] %1", _lids]] call _fnc_verdict;
    deleteVehicle _mountCase;
};
if ( !_withUse ) exitWith {};

// ---------------------------------------------------------------- use
// both use the radio in the case, one after the other (as in the long round) or at the same time
private _fnc_use = {
    params ["_title", "_mounted", "_together"];
    private _answers = if ( _together ) then { ["use", _case, _mounted] call _fnc_both } else { [_player1, _player2] apply { [_x, "use", _case, _mounted] call _fnc_act } };
    private _uses = _answers apply { _x param [0, false] };
    {
        private _client = _forEachIndex + 1;
        { format ["only use, %1, client %2 | [ms, rack, reachable, hearable, rack of this case, m away, allowed, radio exists, accessible radios, hearable radios, handler, racks with this radio, on foot, ACRE2's player] %3", _title, _client, _x] call _fnc_note } forEach (_x param [1, []]);
    } forEach _answers;
    [_uses isEqualTo [true, true], format ["only use, %1: both players use the radio %2 in the open case | client 1 and 2 %3", _title, _mounted, _uses]] call _fnc_verdict;
};
private _fnc_inside = { [{ (_case call _fnc_radioOf) isNotEqualTo "" }, 10] call _fnc_waitFor; uiSleep 2; _case call _fnc_radioOf };
private _fnc_lid = { ["acrex_relay_portable_setLid", [_case, _this]] call CBA_fnc_serverEvent; uiSleep 2 };

private _other = ([_player2, "giveOther", "ACRE_PRC148"] call _fnc_act) param [0, ""];
[_player1, "teleport", [[2, -2] call _fnc_place]] call _fnc_ask;
[_player2, "teleport", [[3, -2] call _fnc_place]] call _fnc_ask;

// as in the long round: both put their radio in at the same moment, only one goes in
private _when = serverTime + 2;
private _asks = [
    [_player1, "relayCase", ["mountAt", _case, _radio, _when]] call _fnc_send,
    [_player2, "relayCase", ["mountAt", _case, _other, _when]] call _fnc_send
];
{ [_x, 30] call _fnc_answer } forEach _asks;
uiSleep 3;
private _mounted = call _fnc_inside;
format ["only use, 1 | client 1 has %1, client 2 has %2, in the case is %3", _radio, _other, _mounted] call _fnc_note;
["1 both mounted at once", _mounted, false] call _fnc_use;
false call _fnc_lid;
true call _fnc_lid;
["2 lid closed and opened", _mounted, true] call _fnc_use;

// client 2 is the one who put it in
[_player2, "takeAt", _case, _mounted, serverTime] call _fnc_act;
uiSleep 3;
[_player2, "mountAt", _case, _mounted, serverTime] call _fnc_act;
["3 taken out and put in again by client 2", call _fnc_inside, true] call _fnc_use;
deleteVehicle _case;

// a case is deleted with its radio: the next radio can get the same ID, the next racks too (that was so in the long round)
private _gone = _goneCase call _fnc_radioOf;
deleteVehicle _goneCase;
uiSleep 1;
_radio = ([_player1, "giveRadio"] call _fnc_act) param [0, ""];
call _fnc_deploy;
uiSleep 1;
[_player1, "mountAt", _case, _radio, serverTime] call _fnc_act;
_mounted = call _fnc_inside;
format ["only use, 4 | deleted with its case: %1, new radio of client 1: %2, in the case is %3, racks %4", _gone, _radio, _mounted, [_case] call acre_sys_rack_fnc_getVehicleRacks] call _fnc_note;
["4 new radio after a case was deleted with its radio", _mounted, false] call _fnc_use;
deleteVehicle _case;
