/*
* Author: Zorn
* A connector box on a radio tower with two players: connected before client 2 joins, a second rack connected by client 2, tower destroyed.
* tools\mptest-local.ps1 -Only towerbox. Part of mptest_fnc_scenarioOnly and only called from there: uses its local functions and
* variables (_fnc_ask, _fnc_place, _player1, ...). Throws the reason when something is missing or on a script error.
*
* Arguments:
* 0: "before": before client 2 joins, "after": everything else <STRING>
*
* Return Value:
* None
*
* Example:
* "before" call mptest_fnc_scenarioTowerBox;
*
* Public: No
*/

params ["_phase"];

private _fnc_errors = { if ( mptest_scriptError isNotEqualTo "" ) then { throw ("script error, " + mptest_scriptError) } };
private _fnc_both = { private _step = _this; [_player1, _player2] apply { [_x, "racks", _step] call _fnc_send } apply { [_x, 60] call _fnc_answer } };

call _fnc_errors;
if ( _phase isEqualTo "before" ) exitWith {
    if !( [{ (missionNamespace getVariable ["acrex_relay_towers_search", []]) isEqualTo [] }, 120] call _fnc_waitFor ) then { throw "the search for the towers of the map didn't end within 120 s" };
    private _boxes = missionNamespace getVariable ["acrex_relay_towers_boxes", []];
    format ["only towerbox, the server has placed %1 boxes on this map at mission start, kinds %2", count _boxes, (_boxes apply { _x select 4 }) call BIS_fnc_consolidateArray] call _fnc_note;
    private _with = _boxes apply { _x select 0 };
    [_boxes isNotEqualTo [] && { _boxes findIf { !(_x select 2) } == -1 } && { count (_with arrayIntersect _with) == count _with }, format ["only towerbox, 1: towers of the map have a box, none has two | %1, %2", count _boxes, (_boxes select [0, 5]) apply { [_x select 4, (_x select 1) distance2D (_x select 3), (getPosATL (_x select 1)) select 2] }]] call _fnc_verdict;

    mptest_tower = createVehicle ["Land_TTowerBig_1_F", [-30, 20] call _fnc_place, [], 0, "CAN_COLLIDE"];
    mptest_towerBox = [mptest_tower] call acrex_relay_towers_fnc_addBox;
    mptest_towerRacks = [];
    for "_i" from 0 to 1 do {
        private _rack = createVehicle ["acrex_stations_desk_station", (getPosATL mptest_towerBox) getPos [3, 90 + 90 * _i], [], 0, "CAN_COLLIDE"];
        _rack setVariable ["acrex_racks_start_radio1", "ACRE_PRC152", true];
        mptest_towerRacks pushBack _rack;
    };
    if !( [{ mptest_towerRacks findIf { !("_id_" in (([_x] call acrex_racks_fnc_getRadios) param [0, ""])) } == -1 }, 90] call _fnc_waitFor ) then { throw "the two racks at the tower didn't get their radios within 90 s" };
    [[mptest_towerRacks select 0, mptest_towerBox] call acrex_racks_fnc_connectServer, "only towerbox, 2: the first rack is connected before client 2 joins"] call _fnc_verdict;
};

mptest_towerRacks params ["_first", "_second"];
private _top = (getPosASL mptest_tower) vectorAdd [0, 0, 40];
{ [_x, "teleport", [(getPosATL mptest_towerBox) getPos [4, 180 + 40 * _forEachIndex]]] call _fnc_ask } forEach [_player1, _player2];
uiSleep 2;
// rack -> [connected, antennas of its radio at the top] on both clients
private _fnc_state = { params ["_rack"]; ["towerAntenna", _rack, _top] call _fnc_both };
private _states = [];
private _ok = [{ _states = [_first] call _fnc_state; _states isEqualTo [[true, true], [true, true]] }, 15] call _fnc_waitFor;
[_ok, format ["only towerbox, 3: both clients, also the late joiner, have its antenna at the top | [connected, at the top] %1", _states]] call _fnc_verdict;

[_player2, "racks", ["connectTo", _second, mptest_towerBox]] call _fnc_ask;
_ok = [{ _states = [_second] call _fnc_state; _states isEqualTo [[true, true], [true, true]] }, 15] call _fnc_waitFor;
[_ok, format ["only towerbox, 4: a second rack, connected by client 2 | %1", _states]] call _fnc_verdict;

mptest_tower setDamage [1, false];
_ok = [{ _states = ([_first] call _fnc_state) + ([_second] call _fnc_state); _states isEqualTo [[false, false], [false, false], [false, false], [false, false]] }, 10] call _fnc_waitFor;
[_ok && { isNull mptest_towerBox }, format ["only towerbox, 5: tower destroyed, the box is gone and both racks are disconnected on both clients | %1", _states]] call _fnc_verdict;
{ deleteVehicle _x } forEach (mptest_towerRacks + [mptest_tower]);
call _fnc_errors;
