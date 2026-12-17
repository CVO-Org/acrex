/*
* Author: Zorn
* Signal checks between the test positions (client, scheduled), as the autotest suites relaySignal / relayObjects do:
* two AN/PRC-152 of this player are put on the ground at the points A and B of each test pair (mptest_pairs) and
* the signal is measured the way ACRE2 asks for it (10 times, 0.25 s apart, so the asynchronous legs arrive):
*   direct    - ACRE2's own calculation (the relay addon's direct path, acrex_relay_directSignalFunc)
*   relays    - the relay signal function (acrex_relay_fnc_getSignal): best of direct and every relay
* at the radio's real power on the real terrain. Logs:
*   R03 per pair: both values, the relay used, its two legs; PASS/FAIL whether a switched-on relay is used and
*       beats the direct path, or a switched-off one is not used
*   R07 a transmitter more than 30 km from every relay: no leg calculated, no relay used
*   R08 time per call of the relay signal function, number of relays, FPS
* The radios and their ground holders are removed afterwards.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] spawn mptest_fnc_checkSignal;
*
* Public: No
*/

#define ROUNDS 10
#define FAR_POSITION [-30000, 15000, 1]

if ( !hasInterface || { !canSuspend } ) exitWith {};

// the relay addon notes which relay it used only while this is on
acrex_relay_trackRelayUse = true;

private _pairs = missionNamespace getVariable ["mptest_pairs", []];
private _points = missionNamespace getVariable ["mptest_points", []];
private _fnc_point = {
    params ["_key"];
    private _index = _points findIf { (_x select 0) isEqualTo _key };
    if ( _index == -1 ) exitWith { [] };
    (_points select _index) select 2
};

// ---------------------------------------------------------------- two radios on the ground
private _addedBackpack = false;
if ( backpack player isEqualTo "" ) then {
    player addBackpack "B_Carryall_mcamo";
    _addedBackpack = true;
};
private _before = [] call acre_api_fnc_getCurrentRadioList;
for "_i" from 1 to 2 do { player addItemToBackpack "ACRE_PRC152" };
private _end = diag_tickTime + 30;
private _fnc_new = { (([] call acre_api_fnc_getCurrentRadioList) - _before) select { ([_x] call acre_api_fnc_getBaseRadio) isEqualTo "ACRE_PRC152" } };
waitUntil { uiSleep 0.5; count (call _fnc_new) >= 2 || { diag_tickTime > _end } };
private _radios = call _fnc_new;
if ( count _radios < 2 ) exitWith {
    ["R03", "FAIL", format ["signal | test radios got no ACRE2 IDs within 30 s: %1", _radios]] call mptest_fnc_log;
    { player removeItem _x } forEach (_radios + ["ACRE_PRC152", "ACRE_PRC152"]);
    if ( _addedBackpack ) then { removeBackpack player };
};
_radios params ["_tx", "_rx"];

private _holders = [];
{
    private _radio = _x;
    private _holder = objNull;
    isNil {
        _holder = createVehicle ["GroundWeaponHolder", getPosATL player, [], 0, "CAN_COLLIDE"];
        _holder addItemCargoGlobal [_radio, 1];
        player removeItem _radio;
    };
    _holders pushBack _holder;
} forEach [_tx, _rx];
if ( _addedBackpack ) then { removeBackpack player };

_end = diag_tickTime + 20;
waitUntil {
    uiSleep 0.5;
    ([_tx, _rx] findIf { private _o = [_x] call acre_sys_radio_fnc_getRadioObject; isNil "_o" || { !(_o in _holders) } }) == -1 || { diag_tickTime > _end }
};
_holders params ["_txHolder", "_rxHolder"];

private _channel = [_tx, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent;
private _frequency = _channel getVariable ["frequencyTX", 60];
private _power = _channel getVariable ["power", 5000];

// the signal of the pair as ACRE2 asks for it, ROUNDS times: [[quality, dBm], relay used]
private _fnc_measure = {
    params ["_function"];
    missionNamespace setVariable [_tx + "_running_count", 0];
    missionNamespace setVariable [_tx + "_best_signal", -992];
    missionNamespace setVariable [_tx + "_best_ant", ""];
    missionNamespace setVariable [_tx + "_best_px", 0];
    private _result = [0, -992];
    for "_i" from 1 to ROUNDS do {
        // unscheduled: from a scheduled script ACRE2 now and then loses an answer, and the path stays open for 30 s
        isNil { _result = [_frequency, _power, _rx, _tx] call _function };
        uiSleep 0.25;
    };
    // the direct signal is asked for once a relay carries (acrex_relay_fnc_getSignal): until it is answered, at most 15 s more
    private _until = diag_tickTime + 15;
    while { _function isEqualTo acrex_relay_fnc_getSignal && { diag_tickTime < _until && { (acrex_relay_directQuality getOrDefault [_tx + ">" + _rx, []]) param [6, false] } } } do {
        isNil { _result = [_frequency, _power, _rx, _tx] call _function };
        uiSleep 0.25;
    };
    [_result, acrex_relay_lastRelayUse getOrDefault [_tx + ">" + _rx, "?"]]
};
private _fnc_place = {
    params ["_holder", "_posATL"];
    _holder setPosATL [_posATL select 0, _posATL select 1, 0];
};
private _fnc_round = { params ["_n"]; (round (_n * 1000)) / 1000 };

// ---------------------------------------------------------------- R03 every test pair
{
    _x params ["_object", "_keyA", "_keyB", "_label"];
    private _posA = [_keyA] call _fnc_point;
    private _posB = [_keyB] call _fnc_point;
    if ( _posA isEqualTo [] || { _posB isEqualTo [] } ) then { continue };

    [_txHolder, _posA] call _fnc_place;
    [_rxHolder, _posB] call _fnc_place;
    uiSleep 1;

    private _relay = (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _object } param [0, createHashMap];
    private _relayId = _relay getOrDefault ["id", -1];
    // off by script or by its rack radio
    private _active = _relayId != -1 && { [_relay, "", ""] call acrex_relay_fnc_isRelayUsable };

    // a new place is like a new transmission: the radios have jumped within the pause between two direct requests
    acrex_relay_directQuality deleteAt (_tx + ">" + _rx);
    (([acrex_relay_directSignalFunc] call _fnc_measure) select 0) params ["_directQ", "_directDbm"];
    ([acrex_relay_fnc_getSignal] call _fnc_measure) params ["_via", "_used"];
    _via params ["_viaQ", "_viaDbm"];

    // the legs of the relay that was used (or of the pair's relay)
    private _legRelay = [_used, _relayId] select (_used isEqualTo "" || { _used isEqualTo "?" });
    private _leg1 = (acrex_relay_legs getOrDefault [format ["acrex_relay_%1_0_%2", _tx, _legRelay], [-992]]) select 0;
    private _leg2 = (acrex_relay_legs getOrDefault [format ["acrex_relay_%1_%2_0", _legRelay, _rx], [-992]]) select 0;

    ["R03", "INFO", format ["signal %1 | %2 mW, %3 MHz, %4 m: direct %5 (%6 dBm) | with relays %7 (%8 dBm), relay used '%9' | legs of relay %10: tx->relay %11 dBm, relay->rx %12 dBm | pair relay id %13 active %14, %15 relays",
        _label, _power, _frequency, round (_posA distance2D _posB),
        [_directQ] call _fnc_round, [_directDbm] call _fnc_round, [_viaQ] call _fnc_round, [_viaDbm] call _fnc_round, _used,
        _legRelay, [_leg1] call _fnc_round, [_leg2] call _fnc_round, _relayId, _active, count (call acrex_relay_fnc_getRelays)]] call mptest_fnc_log;

    // why a relay wasn't used: the whole entries [dBm, requested, waiting, received, frequency and power, ...] and the relay's state
    private _prefix = format ["acrex_relay_%1_", _tx];
    private _suffix = format ["_%1_0", _rx];
    ["R03", "INFO", format ["signal details %1 | diag_tickTime %2, legs %3, relay status %4", _label, diag_tickTime,
        ((keys acrex_relay_legs) select { _prefix in _x || { _suffix in _x } }) apply { [_x, acrex_relay_legs get _x] },
        [_object] call acrex_relay_fnc_getRelayStatus]] call mptest_fnc_log;

    if ( _active ) then {
        // each relay costs a share of the quality: a direct signal better than that wins
        private _directWins = _directQ >= ([1, 1] call acrex_relay_fnc_applyLoss) && { _used isEqualTo "" };
        ["R03", ["FAIL", "PASS"] select (_directWins || { _used isNotEqualTo "" && { _used isNotEqualTo "?" } }), format ["relay used %1 | relay '%2' (pair relay %3)", _label, _used, _relayId]] call mptest_fnc_log;
        ["R03", ["FAIL", "PASS"] select ([_viaQ > _directQ, _viaQ >= _directQ - 0.01] select _directWins), format ["with relays better than direct, or as good when that wins %1 | %2, direct %3", _label, [_viaQ] call _fnc_round, [_directQ] call _fnc_round]] call mptest_fnc_log;
        ["R03", "INFO", format ["terrain shadowing %1 | direct quality %2 - %3", _label, [_directQ] call _fnc_round,
            ["weak: the points still reach each other directly", "the terrain blocks the direct path"] select (_directQ < 0.5)]] call mptest_fnc_log;
    } else {
        ["R04", ["FAIL", "PASS"] select (_used isNotEqualTo _relayId), format ["relay off not used %1 | relay %2 is off or destroyed, used '%3'", _label, _relayId, _used]] call mptest_fnc_log;
    };
} forEach _pairs;

// ---------------------------------------------------------------- R07 30 km filter
private _relays = call acrex_relay_fnc_getRelays;
private _base = ["base"] call _fnc_point;
if ( _base isNotEqualTo [] && { _relays isNotEqualTo [] } ) then {
    _txHolder setPosASL FAR_POSITION;
    [_rxHolder, _base] call _fnc_place;
    uiSleep 1;
    private _distances = _relays apply { round ((getPosASL (_x get "object")) distance2D FAR_POSITION) };
    private _prefix = format ["acrex_relay_%1_", _tx];
    private _fnc_legTimes = { (keys acrex_relay_legs) select { (_x find _prefix) == 0 } apply { [_x, (acrex_relay_legs get _x) select 1] } };
    private _legsBefore = call _fnc_legTimes;
    private _result = [acrex_relay_fnc_getSignal] call _fnc_measure;
    private _legsAfter = call _fnc_legTimes;
    private _requested = _legsAfter - _legsBefore;
    ["R07", ["FAIL", "PASS"] select (_requested isEqualTo [] && { (_result select 1) isEqualTo "" }), format ["30 km filter | transmitter at %1, relays %2 m away: legs requested %3, relay used '%4', signal %5",
        FAR_POSITION, _distances, _requested apply { _x select 0 }, _result select 1, _result select 0]] call mptest_fnc_log;
} else {
    ["R07", "INFO", "30 km filter | no relay or no base position - skipped"] call mptest_fnc_log;
};

// ---------------------------------------------------------------- R08 performance
if ( _pairs isNotEqualTo [] ) then {
    (_pairs select 0) params ["", "_keyA", "_keyB"];
    [_txHolder, [_keyA] call _fnc_point] call _fnc_place;
    [_rxHolder, [_keyB] call _fnc_point] call _fnc_place;
    uiSleep 1;
    [acrex_relay_fnc_getSignal] call _fnc_measure;

    // unscheduled, so the scheduler doesn't split the loop
    private _ms = 0;
    isNil {
        private _t0 = diag_tickTime;
        for "_i" from 1 to 50 do { [_frequency, _power, _rx, _tx] call acrex_relay_fnc_getSignal };
        _ms = (diag_tickTime - _t0) * 1000 / 50;
    };
    private _count = count (call acrex_relay_fnc_getRelays);
    ["R08", ["FAIL", "PASS"] select (_ms < 5), format ["signal call time | %1 ms per call with %2 relays (limit 5 ms), fps %3, legs cached %4",
        (round (_ms * 1000)) / 1000, _count, round diag_fps, count acrex_relay_legs]] call mptest_fnc_log;
};

// ACRE2 gives the IDs of these radios to other players later and keeps the last quality per ID: without this, the first
// transmission of such a player starts with the quality measured here
{
    missionNamespace setVariable [_x + "_running_count", 0];
    missionNamespace setVariable [_x + "_best_signal", -992];
    missionNamespace setVariable [_x + "_best_ant", ""];
    missionNamespace setVariable [_x + "_best_px", 0];
} forEach [_tx, _rx];

{ deleteVehicle _x } forEach _holders;
