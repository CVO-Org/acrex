/*
* Author: Zorn
* The Zeus module "Edit Radio Station Rack" with two players: client 2 is Zeus, client 1 uses the radio that gets replaced.
* tools\mptest-local.ps1 -Only zeusrack. Part of mptest_fnc_scenarioOnly and only called from there: uses its local functions and
* variables (_fnc_ask, _fnc_place, _player1, ...). Throws the reason when something is missing or on a script error.
*
* Arguments:
* 0: "before": before client 2 joins, "after": everything else <STRING>
*
* Return Value:
* None
*
* Example:
* "before" call mptest_fnc_scenarioZeusRack;
*
* Public: No
*/

params ["_phase"];

private _fnc_errors = { if ( mptest_scriptError isNotEqualTo "" ) then { throw ("script error, " + mptest_scriptError) } };
private _fnc_to = { // [unit, step, arguments ...] -> answer
    params ["_unit"];
    private _answer = [_unit, "racks", _this select [1], 60] call _fnc_ask;
    if ( _answer isEqualTo [] ) then { throw format ["no answer from %1 to '%2'", name _unit, _this select 1] };
    call _fnc_errors;
    _answer
};
private _fnc_both = { private _step = _this; [_player1, _player2] apply { [_x, "racks", _step] call _fnc_send } apply { [_x, 60] call _fnc_answer } };
private _fnc_radio = { ([_desk] call acrex_racks_fnc_getRadios) param [0, ""] };

call _fnc_errors;
if ( _phase isEqualTo "before" ) exitWith {
    isNil {
        mptest_zeusRack = createVehicle ["acrex_stations_desk_station", [-6, 8] call _fnc_place, [], 0, "CAN_COLLIDE"];
        mptest_zeusRack setVariable ["acrex_racks_start_radio1", "ACRE_PRC148", true];
        mptest_zeusRack setVariable ["acrex_racks_start_name", "Alpha", true];
    };
};

private _desk = mptest_zeusRack;
if !( [{ "_id_" in (call _fnc_radio) }, 60] call _fnc_waitFor ) then { throw "the desk station for Zeus didn't get its radio within 60 s" };
private _old = call _fnc_radio;
[_player1, "teleport", [[-6, 6] call _fnc_place]] call _fnc_ask;
// far away: distance doesn't count for Zeus
[_player2, "teleport", [mptest_base]] call _fnc_ask;
uiSleep 2;

// ---------------------------------------------------------------- not yet Zeus
[_player2, "zeusSend", _desk, [["name", -1, "Wrong"], ["radio", 0, ""]]] call _fnc_to;
uiSleep 2;
private _now = [[_desk] call acrex_racks_fnc_getName, call _fnc_radio];
[_now isEqualTo ["Alpha", _old], format ["only zeusrack, 1: a player who is no Zeus changes nothing | [name, radio] %1", _now]] call _fnc_verdict;

private _curator = (createGroup sideLogic) createUnit ["ModuleCurator_F", [0, 0, 0], [], 0, "NONE"];
uiSleep 1;
_player2 assignCurator _curator;
if !( [{ (getAssignedCuratorUnit _curator) isEqualTo _player2 }, 15] call _fnc_waitFor ) then { throw "client 2 didn't become Zeus within 15 s" };

// ---------------------------------------------------------------- a radio that is in use is replaced, everything else at the same time
private _use = [_player1, "use", _desk, _old] call _fnc_to;
private _carried = ([_player1, "holds"] call _fnc_to) param [0, []];
[_desk, false] call acrex_racks_fnc_setOpen;
uiSleep 1;
private _window = [_player2, "zeusOpen", _desk] call _fnc_to;
[_use isEqualTo [true] && { _window param [0, false] }, format ["only zeusrack, 2: client 1 uses the radio, the window opens for client 2 | [opened, values] %1", _window]] call _fnc_verdict;
[_player2, "zeusClose", [["radio", 0, "ACRE_PRC152"], ["channel", 0, "4"], ["speaker", 0, true], ["volume", 0, 1], ["name", -1, "Bravo"], ["relayForwarding", -1, "tuned"]]] call _fnc_to;
private _uses = [];
private _gone = [{ _uses = [_player1, "uses", _old] call _fnc_to; _uses isEqualTo [false] }, 5] call _fnc_waitFor;
[_gone, "only zeusrack, 3: client 1 no longer uses the old radio within 5 s"] call _fnc_verdict;
if !( [{ private _radio = call _fnc_radio; "_id_" in _radio && { _radio isNotEqualTo _old } }, 60] call _fnc_waitFor ) then { throw "the new radio isn't in the slot within 60 s" };
private _radio = call _fnc_radio;
private _all = [];
private _ok = [{ _all = ["channel", _radio] call _fnc_both; _all isEqualTo [[4], [4]] }, 30] call _fnc_waitFor;
[_ok && { "acre_prc152" in _radio }, format ["only zeusrack, 4: a PRC-152 on channel 4 on both clients | %1 %2", _radio, _all]] call _fnc_verdict;
_ok = [{ _all = ["speaker", _radio] call _fnc_both; _all isEqualTo [[true, 100], [true, 100]] }, 10] call _fnc_waitFor;
[_ok, format ["only zeusrack, 5: its speaker is on at full volume on both clients, with a closed lid | %1", _all]] call _fnc_verdict;
// a player kilometres away only gets the new mount when coming near (acrex_housings_fnc_animatePart)
[_player2, "teleport", [[-5, 6] call _fnc_place]] call _fnc_ask;
_ok = [{ _all = ["look", _desk] call _fnc_both; _all isEqualTo [[["prc152"], true], [["prc152"], true]] }, 6] call _fnc_waitFor;
[_ok, format ["only zeusrack, 6: both clients see its mount and model | %1", _all]] call _fnc_verdict;
private _holds = ([_player1, "holds"] call _fnc_to) param [0, []];
_now = [[_desk] call acrex_racks_fnc_getName, _holds - _carried, _carried - _holds];
[_now isEqualTo ["Bravo", [], []], format ["only zeusrack, 7: new name, client 1 got no radio and lost none | [name, new ones, missing ones] %1, carried %2", _now, _carried]] call _fnc_verdict;

// ---------------------------------------------------------------- client 1 switches the mode while the window is open
[_desk, true] call acrex_racks_fnc_setOpen;
uiSleep 1;
_window = [_player2, "zeusOpen", _desk] call _fnc_to;
["tuned" in (_window param [1, []]) && { "Bravo" in (_window param [1, []]) }, format ["only zeusrack, 8: the window shows the new values, Tuned among them | %1", _window]] call _fnc_verdict;
[_player1, "switchMode", _desk, 0, "relay"] call _fnc_to;
uiSleep 2;
[_player2, "zeusClose", [["name", -1, "Charlie"]]] call _fnc_to;
uiSleep 2;
_now = [[_desk] call acrex_racks_fnc_getName, [_desk, 0] call acrex_racks_fnc_getMode];
[_now isEqualTo ["Charlie", "relay"], format ["only zeusrack, 9: Zeus changes the name, the mode that client 1 has set meanwhile stays | %1", _now]] call _fnc_verdict;
private _relay = ((call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _desk }) param [0, createHashMap];
[(_relay getOrDefault ["mode", ""]) isEqualTo "tuned", "only zeusrack, 10: as a relay it is Tuned"] call _fnc_verdict;

// ---------------------------------------------------------------- the radio away
[_player2, "zeusOpen", _desk] call _fnc_to;
[_player2, "zeusClose", [["radio", 0, ""]]] call _fnc_to;
_ok = [{ _all = ["look", _desk] call _fnc_both; (call _fnc_radio) isEqualTo "" && { _all isEqualTo [[["empty"], false], [["empty"], false]] } }, 8] call _fnc_waitFor;
[_ok, format ["only zeusrack, 11: the radio is gone on both clients | %1", _all]] call _fnc_verdict;

unassignCurator _curator;
uiSleep 1;
deleteVehicle _curator;
deleteVehicle _desk;
call _fnc_errors;
