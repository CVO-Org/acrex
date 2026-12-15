#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the last known signal of one leg (transmitter -> relay or relay -> receiver) and starts a new calculation
* in ACRE2's extension when it is needed: an end has moved or turned, something else has changed (frequency, power,
* antenna, signal model), or the value is older than LEG_REFRESH. Never while one is still running (the extension has one
* queue, shared with ACRE2's own signals), and at most every LEG_INTERVAL.
* The extension answers asynchronously (acrex_relay_fnc_handleLegReturn). The last value counts until then; without one
* that fits (LEG_MAX_AGE, LEG_MAX_MOVE, other frequency or power) -992 ("still calculating") comes back.
* Calls the extension directly: ACRE2's getSignalCore keeps one result per transmitter and can't be reused for legs.
*
* Arguments:
* 0: Leg ID <STRING>
* 1: Transmitter antenna position ASL <ARRAY>
* 2: Transmitter antenna direction <ARRAY>
* 3: Transmitter antenna class <STRING>
* 4: Receiver antenna position ASL <ARRAY>
* 5: Receiver antenna direction <ARRAY>
* 6: Receiver antenna class <STRING>
* 7: Frequency in MHz <NUMBER>
* 8: Transmit power in mW <NUMBER>
* 9: Signal model of ACRE2 <NUMBER> (default: the player's setting)
* 10: ASK_ALWAYS, ASK_REJECTED (only while no other rejected request is open) or ASK_NEVER <NUMBER> (default: ASK_ALWAYS)
*
* Return Value:
* Signal in dBm, -992 while unknown <NUMBER>
*
* Example:
* ["acrex_relay_a_1", _txPos, _txDir, "ACRE_120CM_VHF_TNC", _rxPos, _rxDir, "ACRE_643CM_VHF_TNC", 60, 5000] call acrex_relay_fnc_calcLeg
*
* Public: No
*/

params ["_id", "_txPos", "_txDir", "_txAntenna", "_rxPos", "_rxDir", "_rxAntenna", "_frequency", "_power", ["_model", acre_sys_signal_signalModel], ["_ask", ASK_ALWAYS]];

(GVAR(legs) getOrDefault [_id, [SIGNAL_PENDING, -1, false, -1, [], [], 0]]) params ["_dBm", "_requested", "_waiting", "_received", "_signature", "_ends", "_duration"];

private _now = diag_tickTime;
private _currentSignature = [
    _frequency, _power, _txAntenna, _rxAntenna,
    _model, acre_sys_signal_terrainScaling, acre_sys_signal_omnidirectionalRadios
];
private _currentEnds = [_txPos, _rxPos, _txDir, _rxDir];

private _fits = _signature isEqualTo _currentSignature;
private _moved = 0;
private _turned = false;
if (_fits) then {
    _ends params ["_oldTxPos", "_oldRxPos", "_oldTxDir", "_oldRxDir"];
    _moved = (_oldTxPos distance _txPos) max (_oldRxPos distance _rxPos);
    _turned = (_oldTxDir vectorCos _txDir) min (_oldRxDir vectorCos _rxDir) < LEG_TURNED;
};

// a dead leg that took long is asked less often
private _interval = LEG_INTERVAL;
private _refresh = LEG_REFRESH;
if (_dBm < LEG_DEAD && { _duration > SLOW_REQUEST }) then {
    _interval = (_duration * LEG_DEAD_MOVED) min LEG_DEAD_MOVED_MAX;
    _refresh = ((_duration * LEG_DEAD_REFRESH) max LEG_REFRESH) min LEG_DEAD_REFRESH_MAX;
};

// one request at a time per leg; LEG_TIMEOUT only for an answer that never comes
private _due = if (_waiting) then {
    _now - _requested > LEG_TIMEOUT
} else {
    _now - _requested >= _interval && { !_fits || { _moved > LEG_MOVED || { _turned || { _now - _received > _refresh } } } }
};

if (_due && { _ask != ASK_ALWAYS }) then {
    GVAR(rejected) params ["_openId", "_openSince"];
    _due = _ask == ASK_REJECTED && { _openId isEqualTo "" || { _now - _openSince > REJECTED_TIMEOUT } };
    if (_due) then {
        GVAR(rejected) set [0, _id];
        GVAR(rejected) set [1, _now];
        GVAR(rejected) set [4, getPosASL acre_player];
    };
};

if (_due) then {
    GVAR(legs) set [_id, [_dBm, _now, true, _received, _signature, _ends, _duration]];
    [
        "process_signal",
        [
            _model,
            _id,
            _txPos, _txDir, _txAntenna,
            _rxPos, _rxDir, _rxAntenna,
            _frequency,
            _power,
            acre_sys_signal_terrainScaling,
            _now,
            0,
            acre_sys_signal_omnidirectionalRadios
        ],
        2,
        FUNC(handleLegReturn),
        [_id, _currentSignature, _currentEnds]
    ] call acre_sys_core_fnc_callExt;
};

if (!_fits || { _moved > LEG_MAX_MOVE || { _now - _received > LEG_MAX_AGE } }) exitWith { SIGNAL_PENDING };

_dBm
