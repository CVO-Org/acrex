/*
* Author: Zorn
* The desk station with two players: what a late joiner and a player far away see of it, both use its radio, Relay Mode takes it from
* both, and the checks on a client. tools\mptest-local.ps1 -Only station. Part of mptest_fnc_scenarioOnly and only called from there:
* uses its local functions and variables (_fnc_ask, _fnc_place, _player1, ...). Throws the reason when something is missing or on a
* script error, as mptest_fnc_scenarioRacks does.
*
* Arguments:
* 0: "before": before client 2 joins, "after": everything else <STRING>
*
* Return Value:
* None
*
* Example:
* "before" call mptest_fnc_scenarioStation;
*
* Public: No
*/

params ["_phase"];

private _fnc_errors = { if ( mptest_scriptError isNotEqualTo "" ) then { throw ("script error, " + mptest_scriptError) } };
private _fnc_to = { // [unit, group of steps, step, arguments ...] -> answer
    params ["_unit", "_group"];
    private _answer = [_unit, _group, _this select [2], 60] call _fnc_ask;
    if ( _answer isEqualTo [] ) then { throw format ["no answer from %1 to '%2'", name _unit, _this select 2] };
    call _fnc_errors;
    _answer
};
private _fnc_both = { private _step = _this; [_player1, _player2] apply { [_x, "racks", _step] call _fnc_send } apply { [_x, 60] call _fnc_answer } };
// every machine shows this mount and has the radio's model in the slot, within 6 s
private _fnc_looks = {
    params ["_title", "_units", "_mount"];
    private _all = [];
    private _ok = [{
        _all = [["look", _desk] call mptest_fnc_racksAct] + (_units apply { [_x, "racks", "look", _desk] call _fnc_to });
        _all findIf { _x isNotEqualTo [[_mount], _mount isNotEqualTo "empty"] } == -1
    }, 6] call _fnc_waitFor;
    [_ok, format ["only station, %1: every machine shows the mount '%2' | [mounts shown, radio model there] %3", _title, _mount, _all]] call _fnc_verdict;
};

// both clients are told the same about the speaker, within 5 s: on or not, volume
private _fnc_speaker = {
    params ["_title", "_wanted"];
    private _told = [];
    private _ok = [{ _told = ["speaker", _radio] call _fnc_both; _told isEqualTo [_wanted, _wanted] }, 5] call _fnc_waitFor;
    [_ok, format ["only station, speaker %1 | [on, volume ^ 3 in %2] wanted %3, client 1 and 2 %4", _title, "%", _wanted, _told]] call _fnc_verdict;
};

call _fnc_errors;
if ( _phase isEqualTo "before" ) exitWith {
    private _desk = objNull;
    isNil {
        _desk = createVehicle ["acrex_stations_desk_station", [-6, 0] call _fnc_place, [], 0, "CAN_COLLIDE"];
        _desk setVariable ["acrex_racks_start_radio1", "ACRE_PRC148", true];
        _desk setVariable ["acrex_racks_start_name", "Command post", true];
        _desk setVariable ["acrex_racks_start_speaker1", true, true];
        _desk setVariable ["acrex_racks_start_volume1", 0.8, true];
        // as the 3DEN attributes do, which run on the server only
        [_desk, "olive"] call acrex_housings_fnc_setLook;
        [_desk, "", "weathered"] call acrex_housings_fnc_setLook;
    };
    if !( [{ "_id_" in (([_desk] call acrex_racks_fnc_getRadios) param [0, ""]) }, 60] call _fnc_waitFor ) then { throw "the desk station didn't get its radio within 60 s" };
    [_player1, "teleport", [[-6, -2] call _fnc_place]] call _fnc_ask;
    mptest_station = _desk;
    // a cabinet as from 3DEN, with a radio in slot 5
    isNil {
        mptest_cabinet = createVehicle ["acrex_stations_cabinet", [-10, 0] call _fnc_place, [], 0, "CAN_COLLIDE"];
        mptest_cabinet setVariable ["acrex_racks_start_slots", 5, true];
        mptest_cabinet setVariable ["acrex_racks_start_radio5", "ACRE_PRC117F", true];
    };
    ["1 before client 2 joins", [_player1], "prc148"] call _fnc_looks;
};

private _desk = mptest_station;
private _radio = ([_desk] call acrex_racks_fnc_getRadios) select 0;
["2 client 2 has joined late, right away", [_player1, _player2], "prc148"] call _fnc_looks;
private _paints = [];
private _painted = [{ _paints = (["paint", _desk] call _fnc_both) apply { _x param [0, ""] }; _paints findIf { !("olive_weathered" in _x) } == -1 }, 5] call _fnc_waitFor;
[_painted, format ["only station, 2: both players see the colour and wear set on the server | %1", _paints]] call _fnc_verdict;
{ [_x, "teleport", [[-6 + _forEachIndex, -2] call _fnc_place]] call _fnc_ask } forEach [_player1, _player2];
uiSleep 2;

if !( [{ "_id_" in (([mptest_cabinet] call acrex_racks_fnc_getRadios) param [4, ""]) }, 60] call _fnc_waitFor ) then { throw "the cabinet didn't get its radio within 60 s" };
private _cabinets = [];
private _high = [{ _cabinets = ["cabinet", mptest_cabinet] call _fnc_both; _cabinets isEqualTo [[[5], 5, 5, true], [[5], 5, 5, true]] }, 6] call _fnc_waitFor;
[_high, format ["only station, 2: a cabinet with five slots and a radio in the highest one, for both players | [size shown, size known, slots, radio model] %1", _cabinets]] call _fnc_verdict;
private _uses = (["use", mptest_cabinet, ([mptest_cabinet] call acrex_racks_fnc_getRadios) select 4] call _fnc_both) apply { _x param [0, true] };
[_uses isEqualTo [false, false], format ["only station, 2: nobody can talk over the cabinet | %1", _uses]] call _fnc_verdict;
deleteVehicle mptest_cabinet;

// 0.8 ^ 3 = 51 %
["on from the start, also for the late joiner", [true, 51]] call _fnc_speaker;
[_player2, "racks", "setSpeaker", _desk, 0, 0.4] call _fnc_to;
["turned down by client 2", [true, 6]] call _fnc_speaker;
[_player1, "racks", "setSpeaker", _desk, 0, 1] call _fnc_to;
["turned up by client 1", [true, 100]] call _fnc_speaker;
[_desk, false] call acrex_racks_fnc_setOpen;
uiSleep 1;
["plays on when it can't be reached (closed lid)", [true, 100]] call _fnc_speaker;
[_desk, true] call acrex_racks_fnc_setOpen;

// both use it, then nobody
_uses = (["use", _desk, _radio] call _fnc_both) apply { _x param [0, false] };
[_uses isEqualTo [true, true], format ["only station, 3: both players use its radio | %1", _uses]] call _fnc_verdict;
[_player1, "racks", "switchMode", _desk, 0, "relay"] call _fnc_to;
private _gone = [{ _uses = (["uses", _radio] call _fnc_both) apply { _x param [0, true] }; _uses isEqualTo [false, false] }, 5] call _fnc_waitFor;
[_gone, format ["only station, 4: switched to Relay Mode by client 1, both lose the radio within 5 s | still in use %1", _uses]] call _fnc_verdict;
_uses = (["use", _desk, _radio] call _fnc_both) apply { _x param [0, true] };
[_uses isEqualTo [false, false], format ["only station, 5: nobody can use it in Relay Mode | %1", _uses]] call _fnc_verdict;

_gone = [{ ((["speaker", _radio] call _fnc_both) apply { _x param [0, true] }) isEqualTo [false, false] }, 5] call _fnc_waitFor;
[_gone, "only station, speaker silent in Relay Mode on both clients"] call _fnc_verdict;

// the checks, on client 2: the two towers of the mission are there
private _checks = [_player2, "racks", "checks", _desk] call _fnc_to;
_checks params ["_hardware", "_direct", "_chained", "_seconds"];
format ["only station, checks on client 2, in %1 s | hardware %2 | direct %3 | chained %4", _seconds, _hardware, _direct, _chained] call _fnc_note;
[_hardware findIf { !(_x select 0) } == -1, "only station, 6: Check hardware, all fine"] call _fnc_verdict;
private _near = relay_medium call _fnc_idOf;
private _found = _direct apply { _x select 2 };
[_near in _found && { _seconds < 25 }, format ["only station, 7: the direct check finds the tower close by (%1) | %2, in %3 s", _near, _found, _seconds]] call _fnc_verdict;
private _grid = mapGridPosition relay_medium;
[(_direct + _chained) findIf { _grid in (_x select 1) } == -1, "only station, 8: no place in the list"] call _fnc_verdict;

// the same for the radio client 2 carries
_checks = [_player2, "racks", "checks", _player2] call _fnc_to;
_found = (_checks select 1) apply { _x select 2 };
[_near in _found, format ["only station, 8: the radio check of client 2 finds the tower close by (%1) | %2", _near, _checks select 1]] call _fnc_verdict;

// the radio out and another one in, by client 2, while client 1 is far away
[_player2, "racks", "switchMode", _desk, 0, "operator"] call _fnc_to;
[_player1, "teleport", [mptest_base]] call _fnc_ask;
uiSleep 1;
[_player2, "racks", "takeAt", _desk, 0, _radio, 0] call _fnc_to;
if !( [{ (((_desk getVariable "acrex_racks_slots") select 0) select 2) == 0 }, 10] call _fnc_waitFor ) then { throw "the radio doesn't come out of the desk station" };
private _other = ([_player2, "racks", "newRadio", "ACRE_PRC77"] call _fnc_to) param [0, ""];
if ( _other isEqualTo "" ) then { throw "client 2 got no PRC-77" };
[_player2, "racks", "mountAt", _desk, 0, _other, 0] call _fnc_to;
if !( [{ ([_desk] call acrex_racks_fnc_getRadios) isEqualTo [_other] }, 15] call _fnc_waitFor ) then { throw "the PRC-77 doesn't get into the desk station" };
[_player1, "teleport", [[-6, -2] call _fnc_place]] call _fnc_ask;
uiSleep 1;
["9 a PRC-77 put in while client 1 was far away", [_player1, _player2], "prc77"] call _fnc_looks;
deleteVehicle _desk;
uiSleep 3;
private _models = (["strayModels"] call _fnc_both) apply { _x param [0, -1] };
[_models isEqualTo [0, 0], format ["only station, 10: deleted, no radio model left on the clients | %1", _models]] call _fnc_verdict;
call _fnc_errors;
