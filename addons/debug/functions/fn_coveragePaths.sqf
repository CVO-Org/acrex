#include "..\script_component.hpp"

/*
* Author: Zorn
* Every connection from the transmitter (acrex_debug_txPos) to the receiver (acrex_debug_rxPos) with the current radio:
* direct, over each relay (transmitter -> relay -> receiver, as the relay addon calculates it), and over two relays in a
* chain. The one the relay addon uses is marked as "used": the best of direct, single relays and - with its setting
* "Relays per transmission" at 2 or more - chains. Chains of more than two relays are not shown.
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

// the relays that forward the frequency, over the radio that does it: [name, antenna position, antenna, power, radio ID]
private _relays = [];
{
    private _radio = [_x, _f, "", ""] call EFUNC(relay,getForwardRadio);
    if (!isNil "_radio" && { _radio isNotEqualTo "" }) then {
        ([_x] call EFUNC(relay,getRelayAntenna)) params ["_pos", "", "_relayAnt"];
        _relays pushBack [format ["R%1", _forEachIndex], _pos, _relayAnt, [_x, _radio] call EFUNC(relay,getRelayPower), _radio];
    };
} forEach (call EFUNC(relay,getRelays));

// the legs: key -> [tx pos, tx antenna, rx pos, rx antenna, power, sensitivity at the receiving end]
private _legs = createHashMap;
_legs set [["d"], [_txPos, _ant, _rxPos, _ant, _mW, [_sensMin, _sensMax]]];
{
    _x params ["", "_pos", "_relayAnt", "_relayMW", "_radio"];
    _legs set [["t", _forEachIndex], [_txPos, _ant, _pos, _relayAnt, _mW, [_radio] call EFUNC(relay,getSensitivity)]];
    _legs set [["r", _forEachIndex], [_pos, _relayAnt, _rxPos, _ant, _relayMW, [_sensMin, _sensMax]]];
    private _i = _forEachIndex;
    {
        if (_forEachIndex != _i) then { _legs set [["rr", _i, _forEachIndex], [_pos, _relayAnt, _x select 1, _x select 2, _relayMW, [_x select 4] call EFUNC(relay,getSensitivity)]] };
    } forEach _relays;
} forEach _relays;

// ask the extension; send the missing legs again twice at most
GVAR(pathRun) = (missionNamespace getVariable [QGVAR(pathRun), 0]) + 1;
GVAR(pathAnswers) = createHashMap;
private _fnc_send = {
    params ["_key", "_leg"];
    _leg params ["_from", "_fromAnt", "_to", "_toAnt", "_power"];
    // unscheduled, see acrex_debug_fnc_coverageSend
    isNil {
        [
            "process_signal",
            [acre_sys_signal_signalModel, "acrex_debug_path" + str _key, _from, [0, 1, 0], _fromAnt, _to, [0, 1, 0], _toAnt, _f, _power,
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
private _px = createHashMap;
{
    private _dBm = GVAR(pathAnswers) get _x;
    if (isNil "_dBm") then { _px set [_x, QUALITY_UNKNOWN]; continue };
    (_y select 5) params ["_min", "_max"];
    _px set [_x, [0 max ((_dBm - _min) / (_max - _min)) min 1, 0] select (_dBm < SIGNAL_MIN_VALID)];
} forEach _legs;

// the connections: [quality, hops (names), leg qualities, points, kind (0 direct, 1 one relay, 2 chain)]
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
_paths = [_paths, [], { (_x select 0) * 10 - (_x select 4) * 0.001 }, "DESCEND"] call BIS_fnc_sortBy;

// the one the relay addon uses: the best, with fewer relays on a tie
private _usable = _paths select { (_x select 4) <= round EGVAR(relay,set_maxRelays) };
private _used = _usable select 0;
{ if ((_x select 0) > (_used select 0) || { (_x select 0) == (_used select 0) && { (_x select 4) < (_used select 4) } }) then { _used = _x } } forEach _usable;
GVAR(paths) = _paths apply { _x + [_x isEqualTo _used] };
diag_log text format ["[acrex_debug] paths: %1 connections, %2 legs (%3 answered), used: %4 %5", count _paths, count _legs, count GVAR(pathAnswers), _used select 1, _used select 0];

[] call FUNC(coveragePathsDraw);
