/*
* Author: Zorn
* A Radio Station Rack as a relay without a ground spike, seen by a client far away, a late joiner and the server:
* tools\mptest-local.ps1 -Only rackrelay. Part of mptest_fnc_scenarioOnly and only called from there: uses its local functions and
* variables (_fnc_ask, _fnc_place, _player1, ...). A plain box with two slots is the rack. Throws the reason when something is missing
* or on a script error, as mptest_fnc_scenarioRacks does.
*
* Arguments:
* 0: "before": before client 2 joins, "after": everything else <STRING>
*
* Return Value:
* None
*
* Example:
* "before" call mptest_fnc_scenarioRackRelay;
*
* Public: No
*/

// MHz: both radios cover it, the AN/PRC-152 in the first slot goes first
#define FREQUENCY 60

params ["_phase"];

private _fnc_errors = { if ( mptest_scriptError isNotEqualTo "" ) then { throw ("script error, " + mptest_scriptError) } };
private _fnc_step = { // [unit, step, arguments ...] -> answer
    params ["_unit"];
    private _answer = [_unit, "racks", _this select [1], 60] call _fnc_ask;
    if ( _answer isEqualTo [] ) then { throw format ["no answer from %1 to '%2'", name _unit, _this select 1] };
    call _fnc_errors;
    _answer
};
// what every machine has to know: [on, radios in Relay Mode, the one that forwards, its antenna], looked at until all agree, at most
// about 12 s; and the tip of the antenna where the server has it, a signal from it on each client
private _fnc_check3 = {
    params ["_title", "_box", "_units", "_wanted"];
    private _start = diag_tickTime;
    private _all = [];
    private _known = false;
    waitUntil {
        _all = [["relay", _box, FREQUENCY] call mptest_fnc_racksAct] + (_units apply { [_x, "relay", _box, FREQUENCY] call _fnc_step });
        _known = _all findIf { (_x select [0, 4]) isNotEqualTo _wanted } == -1;
        if ( !_known ) then { uiSleep 0.5 };
        _known || { diag_tickTime - _start > 12 }
    };
    private _took = round (1000 * (diag_tickTime - _start));
    { format ["only rackrelay, %1, %2 | [on, radios, forwards, antenna, tip, works, m away, dBm] %3", _title, ["server", "client 1", "client 2"] select _forEachIndex, _x] call _fnc_note } forEach _all;
    [_known, format ["only rackrelay, %1: every machine knows the radios in Relay Mode and the antenna | after %2 ms, wanted %3, known %4", _title, _took, _wanted, _all apply { _x select [0, 4] }]] call _fnc_verdict;
    if ( !(_wanted select 0) ) exitWith {};
    private _tip = (_all select 0) select 4;
    private _off = _all apply { (_x select 4) vectorDistance _tip };
    [_off findIf { _x > 0.5 } == -1 && { _all findIf { !(_x select 5) } == -1 }, format ["only rackrelay, %1: it works on every machine, the tip of the antenna is in the same place | m from the server's %2, works %3", _title, _off, _all apply { _x select 5 }]] call _fnc_verdict;
    private _signals = (_all select [1]) apply { _x select 7 };
    [!(-992 in _signals), format ["only rackrelay, %1: each client can work out a signal from there | dBm %2, m away %3", _title, _signals, (_all select [1]) apply { _x select 6 }]] call _fnc_verdict;
};

call _fnc_errors;
if ( _phase isEqualTo "before" ) exitWith {
    // far beyond the view distance before the box is there: this client never sees it
    [_player1, "teleport", [mptest_base]] call _fnc_ask;
    uiSleep 2;
    private _box = createVehicle ["Box_NATO_Equip_F", [-6, 14] call _fnc_place, [], 0, "CAN_COLLIDE"];
    _box allowDamage false;
    [_box, [["slots", 2], ["modes", ["operator", "relay"]]]] call acrex_racks_fnc_initRack;
    [_box, 0, "ACRE_PRC152"] call acrex_racks_fnc_createRadio;
    [_box, 1, "ACRE_PRC117F"] call acrex_racks_fnc_createRadio;
    if !( [{ !("" in ([_box] call acrex_racks_fnc_getRadios)) }, 60] call _fnc_waitFor ) then { throw format ["the rack didn't get its radios within 60 s | %1", _box getVariable ["acrex_racks_slots", []]] };
    mptest_rackRelayBox = _box;
    private _second = ([_box] call acrex_racks_fnc_getRadios) select 1;
    ["1 far away, before client 2 joins", _box, [_player1], [true, [_second], _second, "ACRE_123CM_VHF_TNC"]] call _fnc_check3;
};

private _box = mptest_rackRelayBox;
([_box] call acrex_racks_fnc_getRadios) params ["_first", "_second"];
private _both = [_player1, _player2];
["2 client 2 joined late, client 1 far away", _box, _both, [true, [_second], _second, "ACRE_123CM_VHF_TNC"]] call _fnc_check3;

// client 2 switches at the rack, client 1 stays far away
[_player2, "teleport", [[-6, 12] call _fnc_place]] call _fnc_ask;
uiSleep 2;
[_player2, "switchMode", _box, 0, "relay"] call _fnc_step;
["3 client 2 has switched the first slot to Relay Mode", _box, _both, [true, [_first, _second], _first, "ACRE_100CM_VHF_TNC"]] call _fnc_check3;
[_player2, "switchMode", _box, 1, "operator"] call _fnc_step;
["4 and the second one to Radio Operator Mode", _box, _both, [true, [_first], _first, "ACRE_100CM_VHF_TNC"]] call _fnc_check3;

// a ground spike with mast, connected and disconnected
private _place = [-2, 14] call _fnc_place;
private _spike = createVehicle ["vhf30108Item", _place, [], 0, "CAN_COLLIDE"];
["acrex_racks_connect", [_box, _spike, _player2]] call CBA_fnc_serverEvent;
["5 ground spike with mast connected", _box, _both, [true, [_first], _first, "ACRE_643CM_VHF_TNC"]] call _fnc_check3;
["acrex_racks_disconnect", [_box]] call CBA_fnc_serverEvent;
["6 disconnected again", _box, _both, [true, [_first], _first, "ACRE_100CM_VHF_TNC"]] call _fnc_check3;

[_player2, "switchMode", _box, 0, "operator"] call _fnc_step;
private _all = [];
private _off = [{
    _all = ([["relay", _box, FREQUENCY] call mptest_fnc_racksAct] + (_both apply { [_x, "relay", _box, FREQUENCY] call _fnc_step })) apply { _x select [0, 3] };
    _all findIf { _x isNotEqualTo [false, [], "none"] } == -1
}, 12] call _fnc_waitFor;
[_off, format ["only rackrelay, 7 both in Radio Operator Mode: off on every machine | %1", _all]] call _fnc_verdict;
{ deleteVehicle _x } forEach [_box, _spike];
call _fnc_errors;
