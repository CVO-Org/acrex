#include "..\script_component.hpp"

/*
* Author: Zorn
* Every connection from the transmitter (acrex_debug_txPos) to the receiver (acrex_debug_rxPos) with the current radio:
* direct, over each relay (transmitter -> relay -> receiver, as the relay addon calculates it), and over each pair of relays
* in a chain. Longer chains up to the relay addon's setting "Relays per transmission": per number of relays the best one, if
* it is better than everything shorter - the relay addon never takes a longer way that isn't.
* The one the relay addon uses is marked as "used", by the same rules as acrex_relay_fnc_getSignal and fnc_getChain.
* Draws the connections on the map and lists them in the diary.
* With the multipath model, a leg that LOS Simple finds no contact for isn't calculated: it could hold up ACRE2 for minutes.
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
// [name, antenna position, antenna, power, sensitivity, antenna direction, relay ID]
private _relays = [];
{
    private _radio = [_x, _f, "", ""] call EFUNC(relay,getForwardRadio);
    if (!isNil "_radio") then {
        ([_x, _radio] call EFUNC(relay,getRelayAntenna)) params ["_pos", "_dir", "_relayAnt"];
        private _sens = if (_radio isEqualTo "") then { [_sensMin, _sensMax] } else { [_radio] call EFUNC(relay,getSensitivity) };
        _relays pushBack [format ["R%1", _forEachIndex], _pos, _relayAnt, [_x, _radio] call EFUNC(relay,getRelayPower), _sens, _dir, _x get "id"];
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

// asks the extension for these legs with this signal model, a few at a time; the answers are in acrex_debug_pathAnswers.
// Nothing is sent twice: the extension has one queue, a missing answer only means that something slow is in front of it
GVAR(pathRun) = (missionNamespace getVariable [QGVAR(pathRun), 0]) + 1;
private _run = GVAR(pathRun);
private _fnc_ask = {
    params ["_asked", "_model"];
    GVAR(pathAnswers) = createHashMap;
    private _keys = keys _asked;
    private _sent = 0;
    private _count = 0;
    private _last = diag_tickTime;
    waitUntil {
        private _answered = count GVAR(pathAnswers);
        if (_answered != _count) then { _count = _answered; _last = diag_tickTime };
        while { _sent < count _keys && { _sent - _answered < PATHS_OPEN && { _run == GVAR(pathRun) } } } do {
            private _key = _keys select _sent;
            _sent = _sent + 1;
            (_asked get _key) params ["_from", "_fromAnt", "_to", "_toAnt", "_power", "", "_fromDir", "_toDir"];
            // unscheduled, see acrex_debug_fnc_coverageSend
            isNil {
                [
                    "process_signal",
                    [_model, "acrex_debug_path" + str _key, _from, _fromDir, _fromAnt, _to, _toDir, _toAnt, _f, _power,
                        acre_sys_signal_terrainScaling, diag_tickTime, 0, acre_sys_signal_omnidirectionalRadios],
                    2,
                    {
                        params ["_cbArgs", "_result"];
                        _cbArgs params ["_key", "_run"];
                        if (_run != GVAR(pathRun)) exitWith {};
                        GVAR(pathAnswers) set [_key, if (_result isEqualTo []) then { -999 } else { _result select 1 }];
                    },
                    [_key, _run]
                ] call acre_sys_core_fnc_callExt;
            };
        };
        _answered >= count _keys || { diag_tickTime - _last > PATH_TIMEOUT || { _run != GVAR(pathRun) } }
    };
    count GVAR(pathAnswers) >= count _keys
};

// the multipath model can take minutes for a path without contact, and nobody hears anything until it's done. So LOS Simple is
// asked first, as in acrex_relay_fnc_getSignal, and the legs it finds nothing for aren't calculated
private _complete = true;
if (acre_sys_signal_signalModel == PATH_MULTIPATH_MODEL) then {
    _complete = [_legs, PATH_ESTIMATE_MODEL] call _fnc_ask;
    if (!_complete) exitWith {};
    {
        private _dBm = GVAR(pathAnswers) get _x;
        if ((_x select 0) isEqualTo "rr") then {
            if (_dBm >= PATH_DEAD) then { continue };
            // the relay addon calculates such a link once nobody transmits
            _x params ["", "_from", "_to"];
            private _known = [(_relays select _from) select 6, (_relays select _to) select 6, _f] call EFUNC(relay,getLink);
            if (_known >= SIGNAL_MIN_VALID) then {
                ((_relays select _to) select 4) params ["_min", "_max"];
                _px set [_x, 0 max ((_known - _min) / (_max - _min)) min 1];
            } else {
                _px set [_x, QUALITY_SKIPPED];
            };
        } else {
            if (_dBm <= _sensMin) then { _px set [_x, QUALITY_SKIPPED] };
        };
    } forEach (keys _legs);
    { _legs deleteAt _x } forEach (keys _px);
};
if (_complete) then { [_legs, acre_sys_signal_signalModel] call _fnc_ask } else { GVAR(pathAnswers) = createHashMap };
// started again in the meantime
if (_run != GVAR(pathRun)) exitWith {};

// quality of a leg at its receiving end, QUALITY_UNKNOWN when its answer never came (as the lowest values this one and
// QUALITY_SKIPPED make every connection over that leg the same)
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
// A leg without an answer, or one that wasn't calculated, counts as none here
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

// the one the relay addon uses: the best, with fewer relays on a tie. No relay when the direct signal is good. Unknown and
// not calculated count as no contact, or a way without contact would be better than those
private _used = (_usable select { (_x select 4) == 0 }) select 0;
if ((_used select 0) < PATH_DIRECT_GOOD) then {
    {
        private _quality = (_x select 0) max 0;
        private _best = (_used select 0) max 0;
        if (_quality > _best || { _quality == _best && { (_x select 4) < (_used select 4) } }) then { _used = _x };
    } forEach _usable;
};
GVAR(paths) = _paths apply { _x + [_x isEqualTo _used] };
diag_log text format ["[acrex_debug] paths: %1 connections, %2 legs (%3 answered), %6 without contact for LOS Simple (not calculated), used: %4 %5", count _paths, count _legs, count GVAR(pathAnswers), _used select 1, _used select 0, { _x == QUALITY_SKIPPED } count values _px];

[] call FUNC(coveragePathsDraw);
