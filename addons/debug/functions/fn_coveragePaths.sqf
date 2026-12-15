#include "..\script_component.hpp"

/*
* Author: Zorn
* Every connection from the transmitter (acrex_debug_txPos) to the receiver (acrex_debug_rxPos) with the current radio:
* direct, over each relay (transmitter -> relay -> receiver, as the relay addon calculates it), and over each pair of relays
* in a chain. Longer chains up to the relay addon's setting "Relays per transmission": per number of relays the best one, if
* it is better than everything shorter - the relay addon never takes a longer way that isn't.
* The one the relay addon uses is marked as "used", by the same rules as acrex_relay_fnc_getSignal and fnc_getChain.
* Draws the connections on the map and lists them in the diary.
* A leg's quality: ACRE2's signal at the receiving end (relays: their own radio's sensitivity); a connection's quality: its weakest leg.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] call acrex_debug_fnc_coveragePaths
*
* Public: Yes
*/

if (!canSuspend) exitWith { [] spawn FUNC(coveragePaths) };
if !((missionNamespace getVariable [QGVAR(txPos), 0]) isEqualType [] && { (missionNamespace getVariable [QGVAR(rxPos), 0]) isEqualType [] }) exitWith {
    hint localize LSTRING(hint_pathsNeedPoints);
};

(GVAR(radios) select GVAR(radioIndex)) params ["_radioName", "_sensMin", "_sensMax", "_ant", "_f"];
private _mW = GVAR(power);
private _txPos = GVAR(txPos) vectorAdd [0, 0, GVAR(height)];
private _rxPos = GVAR(rxPos) vectorAdd [0, 0, 1.5];

// the relays that forward the frequency, over the radio that does it. A relay without a radio counts as the receiver's radio:
// [name, antenna position, antenna, power, sensitivity, antenna direction]
private _relays = [];
{
    private _radio = [_x, _f, "", ""] call EFUNC(relay,getForwardRadio);
    if (!isNil "_radio") then {
        ([_x] call EFUNC(relay,getRelayAntenna)) params ["_pos", "_dir", "_relayAnt"];
        private _sens = if (_radio isEqualTo "") then { [_sensMin, _sensMax] } else { [_radio] call EFUNC(relay,getSensitivity) };
        _relays pushBack [format ["R%1", _forEachIndex], _pos, _relayAnt, [_x, _radio] call EFUNC(relay,getRelayPower), _sens, _dir];
    };
} forEach (call EFUNC(relay,getRelays));

// the legs: key -> [tx pos, tx antenna, rx pos, rx antenna, power, sensitivity at the receiving end, tx direction, rx direction]
private _north = [0, 1, 0];
private _legs = createHashMap;
_legs set [["d"], [_txPos, _ant, _rxPos, _ant, _mW, [_sensMin, _sensMax], _north, _north]];
{
    _x params ["", "_pos", "_relayAnt", "_relayMW", "_sens", "_dir"];
    _legs set [["t", _forEachIndex], [_txPos, _ant, _pos, _relayAnt, _mW, _sens, _north, _dir]];
    _legs set [["r", _forEachIndex], [_pos, _relayAnt, _rxPos, _ant, _relayMW, [_sensMin, _sensMax], _dir, _north]];
    private _i = _forEachIndex;
    {
        if (_forEachIndex != _i) then { _legs set [["rr", _i, _forEachIndex], [_pos, _relayAnt, _x select 1, _x select 2, _relayMW, _x select 4, _dir, _x select 5]] };
    } forEach _relays;
} forEach _relays;

// the relay addon doesn't use a leg to or from a relay that is longer than this
private _px = createHashMap;
{
    if (_x isNotEqualTo ["d"] && { ((_legs get _x) select 0) distance ((_legs get _x) select 2) > PATH_MAX_LEG }) then { _px set [_x, 0]; _legs deleteAt _x };
} forEach (keys _legs);

// ask the extension; send the missing legs again twice at most
GVAR(pathRun) = (missionNamespace getVariable [QGVAR(pathRun), 0]) + 1;
GVAR(pathAnswers) = createHashMap;
private _fnc_send = {
    params ["_key", "_leg"];
    _leg params ["_from", "_fromAnt", "_to", "_toAnt", "_power", "", "_fromDir", "_toDir"];
    // unscheduled, see acrex_debug_fnc_coverageSend
    isNil {
        [
            "process_signal",
            [acre_sys_signal_signalModel, "acrex_debug_path" + str _key, _from, _fromDir, _fromAnt, _to, _toDir, _toAnt, _f, _power,
                acre_sys_signal_terrainScaling, diag_tickTime, 0, acre_sys_signal_omnidirectionalRadios],
            2,
            {
                params ["_cbArgs", "_result"];
                _cbArgs params ["_key", "_run"];
                if (_run != GVAR(pathRun)) exitWith {};
                GVAR(pathAnswers) set [_key, if (_result isEqualTo []) then { -999 } else { _result select 1 }];
            },
            [_key, GVAR(pathRun)]
        ] call acre_sys_core_fnc_callExt;
    };
};
for "_try" from 0 to 2 do {
    { if !(_x in GVAR(pathAnswers)) then { [_x, _y] call _fnc_send } } forEach _legs;
    private _until = diag_tickTime + PATH_RETRY_AFTER;
    waitUntil { sleep 0.1; count GVAR(pathAnswers) >= count _legs || { diag_tickTime > _until } };
    if (count GVAR(pathAnswers) >= count _legs) exitWith {};
};

// quality of a leg at its receiving end, QUALITY_UNKNOWN when its answer never came (as the lowest value it makes every
// connection over that leg unknown)
{
    private _dBm = GVAR(pathAnswers) get _x;
    if (isNil "_dBm") then { _px set [_x, QUALITY_UNKNOWN]; continue };
    (_y select 5) params ["_min", "_max"];
    _px set [_x, [0 max ((_dBm - _min) / (_max - _min)) min 1, 0] select (_dBm < SIGNAL_MIN_VALID)];
} forEach _legs;

// the connections: [quality, hops (names), leg qualities, points, number of relays]
private _tx2 = _txPos select [0, 2];
private _rx2 = _rxPos select [0, 2];
private _paths = [[_px get ["d"], [], [_px get ["d"]], [_tx2, _rx2], 0]];
{
    _x params ["_name", "_pos"];
    private _l = [_px get ["t", _forEachIndex], _px get ["r", _forEachIndex]];
    _paths pushBack [selectMin _l, [_name], _l, [_tx2, _pos select [0, 2], _rx2], 1];
    private _i = _forEachIndex;
    {
        if (_forEachIndex != _i) then {
            private _l2 = [_px get ["t", _i], _px get ["rr", _i, _forEachIndex], _px get ["r", _forEachIndex]];
            _paths pushBack [selectMin _l2, [_name, _x select 0], _l2, [_tx2, _pos select [0, 2], (_x select 1) select [0, 2], _rx2], 2];
        };
    } forEach _relays;
} forEach _relays;

// what the relay addon may use: as many relays as its setting allows, none when it's off; the ends of a chain only among the
// nearest relays to the transmitter and to the receiver
private _maxRelays = [0, round EGVAR(relay,set_maxRelays)] select EGVAR(relay,set_enabled);
private _fnc_near = {
    params ["_end"];
    private _near = [];
    { _near pushBack [_end distance (_x select 1), _forEachIndex] } forEach _relays;
    _near sort true;
    (_near select [0, PATH_CHAIN_ENDS]) apply { _x select 1 }
};
private _first = [_txPos] call _fnc_near;
private _last = [_rxPos] call _fnc_near;
private _names = _relays apply { _x select 0 };
private _usable = _paths select {
    _x params ["", "_hops", "", "", "_kind"];
    _kind <= _maxRelays && { _kind < 2 || { (_names find (_hops select 0)) in _first && { (_names find (_hops select -1)) in _last } } }
};

// the best way to each relay with one relay more per round, as in acrex_relay_fnc_getChain: [quality, indices in _relays].
// A leg without an answer counts as none here
private _ways = [];
{ _ways pushBack [[0, (_px get ["t", _forEachIndex]) max 0] select (_forEachIndex in _first), [_forEachIndex]] } forEach _relays;
for "_round" from 2 to _maxRelays do {
    private _next = +_ways;
    private _better = false;
    {
        _x params ["_quality", "_indices"];
        if (_quality <= 0) then { continue };
        private _from = _forEachIndex;
        {
            if (_forEachIndex in _indices) then { continue };
            private _through = _quality min (_px get ["rr", _from, _forEachIndex]);
            if (_through > ((_next select _forEachIndex) select 0)) then {
                _next set [_forEachIndex, [_through, _indices + [_forEachIndex]]];
                _better = true;
            };
        } forEach _relays;
    } forEach _ways;
    if (!_better) exitWith {};
    _ways = _next;

    // every pair is there already
    if (_round < 3) then { continue };
    private _best = selectMax (_usable apply { _x select 0 }) max 0;
    private _longer = [];
    {
        _x params ["_quality", "_indices"];
        if !(_forEachIndex in _last) then { continue };
        private _total = _quality min (_px get ["r", _forEachIndex]);
        if (_total > _best) then { _best = _total; _longer = _indices };
    } forEach _ways;
    if (_longer isEqualTo []) then { continue };

    private _l = [_px get ["t", _longer select 0]];
    for "_i" from 1 to (count _longer - 1) do { _l pushBack (_px get ["rr", _longer select (_i - 1), _longer select _i]) };
    _l pushBack (_px get ["r", _longer select -1]);
    private _points = [_tx2] + (_longer apply { ((_relays select _x) select 1) select [0, 2] }) + [_rx2];
    private _path = [_best, _longer apply { _names select _x }, _l, _points, count _longer];
    _paths pushBack _path;
    _usable pushBack _path;
};
_paths = [_paths, [], { (_x select 0) * 10 - (_x select 4) * 0.001 }, "DESCEND"] call BIS_fnc_sortBy;

// the one the relay addon uses: the best, with fewer relays on a tie. No relay when the direct signal is good
private _used = (_usable select { (_x select 4) == 0 }) select 0;
if ((_used select 0) < PATH_DIRECT_GOOD) then {
    { if ((_x select 0) > (_used select 0) || { (_x select 0) == (_used select 0) && { (_x select 4) < (_used select 4) } }) then { _used = _x } } forEach _usable;
};
GVAR(paths) = _paths apply { _x + [_x isEqualTo _used] };
diag_log text format ["[acrex_debug] paths: %1 connections, %2 legs (%3 answered), used: %4 %5", count _paths, count _legs, count GVAR(pathAnswers), _used select 1, _used select 0];

[] call FUNC(coveragePathsDraw);
