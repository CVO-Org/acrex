#include "..\script_component.hpp"

/*
* Author: Zorn
* ACRE2 custom signal function (acre_api_fnc_setCustomSignalFunc): the signal between two radios,
* either direct or over a relay - whichever is better.
* Runs on the receiving client, every 0.2 s per radio pair while someone transmits.
*
* Over a relay the signal is the weaker of its two legs:
*   leg 1: transmitter -> relay, judged with the relay radio's sensitivity (no radio: the receiver's)
*   leg 2: relay -> receiver, sent with the relay's power, judged with the receiver's sensitivity
*
* ACRE2's extension calculates one signal after the other, so relays must not hold up the direct signal:
*   - at most MAX_RELAYS relays per radio pair: the one in use, then the shortest way over the relay. Only when none of
*     them has contact, the next ones get their turn (NO_CONTACT_TIME)
*   - no relay when the direct signal is good (DIRECT_GOOD) or a relay is further than MAX_LEG_DISTANCE from either radio
*   - the direct signal is asked for first when the radios are close or heard each other directly before, otherwise the
*     relays first: a direct path behind hills can take long and would hold them up
*   - while a relay carries the contact, a direct signal that is too weak is only asked for now and then (DIRECT_RETRY_*)
*   - both legs are asked for at the same time, and kept while nobody moves (acrex_relay_fnc_calcLeg)
* v1 ("Relay - Open"): a relay forwards every frequency.
*
* While a leg is still being calculated and nothing can be heard yet, the result is [0, -992]: ACRE2 then asks again
* right away and holds the transmission back (sys_core fnc_processRadioSpeaker, the radios' handleMultipleTransmissions).
* With [0, <direct dBm>] instead, the start of a transmission that only the relay carries would be lost.
*
* Arguments:
* 0: Frequency in MHz <NUMBER>
* 1: Transmit power in mW <NUMBER>
* 2: Receiving radio ID <STRING>
* 3: Transmitting radio ID <STRING>
*
* Return Value:
* [signal quality 0..1, signal in dBm] <ARRAY>
*
* Example:
* [60, 5000, "acre_prc152_id_2", "acre_prc152_id_1"] call acrex_relay_fnc_getSignal
*
* Public: No
*/

params ["_frequency", "_power", "_rxId", "_txId"];

private _useKey = _txId + ">" + _rxId;

private _signal = _this call {
    if (GVAR(trackRelayUse)) then { GVAR(lastRelayUse) set [_useKey, ""]; };

    if !(SET(enabled)) exitWith { _this call GVAR(directSignalFunc) };

    private _relays = (call FUNC(getRelays)) select { _x get "active" && { alive (_x get "object") } };
    if (_relays isEqualTo []) exitWith { _this call GVAR(directSignalFunc) };

    private _txAntennas = [_txId] call FUNC(getAntennas);
    private _rxAntennas = [_rxId] call FUNC(getAntennas);
    if (_txAntennas isEqualTo [] || { _rxAntennas isEqualTo [] }) exitWith { _this call GVAR(directSignalFunc) };

    private _now = diag_tickTime;
    private _txPos0 = (_txAntennas select 0) select 2;
    private _rxPos0 = (_rxAntennas select 0) select 2;
    private _inUse = (GVAR(relayInUse) getOrDefault [_useKey, [0, ""]]) select 1;

    // the order to ask in: [0: in use, 1: by distance, 2: had no contact, the longest ago first; value; index; antenna]
    private _candidates = [];
    {
        private _antenna = [_x] call FUNC(getRelayAntenna);
        private _distance1 = _txPos0 distance (_antenna select 0);
        private _distance2 = (_antenna select 0) distance _rxPos0;

        // too far away for either leg: not worth asking the extension
        if (_distance1 > MAX_LEG_DISTANCE || { _distance2 > MAX_LEG_DISTANCE }) then { continue };

        private _id = _x get "id";
        private _noContact = (GVAR(noContact) getOrDefault [format ["%1|%2", _useKey, _id], [-1e6]]) select 0;
        _candidates pushBack (switch (true) do {
            case (_id isEqualTo _inUse): { [0, 0, _forEachIndex, _antenna] };
            case (_now - _noContact < NO_CONTACT_TIME): { [2, _noContact, _forEachIndex, _antenna] };
            default { [1, _distance1 + _distance2, _forEachIndex, _antenna] };
        });
    } forEach _relays;
    if (_candidates isEqualTo []) exitWith { _this call GVAR(directSignalFunc) };
    _candidates sort true;

    private _direct = [];
    private _bestPx = 0;
    private _bestDbm = SIGNAL_PENDING;
    private _ownDirect = GVAR(directSignalFunc) isEqualTo GVAR(acreSignalFunc);
    private _signature = [_frequency, _power, (_txAntennas select 0) select 0, (_rxAntennas select 0) select 0, acre_sys_signal_signalModel];

    (GVAR(directQuality) getOrDefault [_useKey, [-1e6, 0, SIGNAL_PENDING, [], [], 0, false]])
        params ["_lastTime", "_lastPx", "_lastDbm", "_lastSignature", "_lastEnds", "_duration", "_waiting"];

    // ACRE2 has answered the last request: its value, and how long it took. -992: the transmission ended in between
    if (_waiting && { (missionNamespace getVariable [_txId + "_running_count", 0]) <= 0 }) then {
        private _answer = missionNamespace getVariable [_txId + "_best_signal", SIGNAL_PENDING];
        _waiting = false;
        if (_answer != SIGNAL_PENDING) then {
            _lastDbm = _answer;
            _lastPx = [_answer, _rxId] call FUNC(dbmToPx);
            _duration = _now - _lastTime;
        };
        GVAR(directQuality) set [_useKey, [_lastTime, _lastPx, _lastDbm, _lastSignature, _lastEnds, _duration, _waiting]];
    };

    private _fnc_direct = {
        _direct = _this call GVAR(directSignalFunc);
        _direct params [ ["_px", 0], ["_dBm", SIGNAL_PENDING] ];
        // ACRE2 calculates the quality from the signal before this one (sys_signal fnc_handleSignalReturn), so the first
        // answer of a transmission has quality 0. A foreign signal function has its own quality
        if (_ownDirect) then { _px = [_dBm, _rxId] call FUNC(dbmToPx) };
        _bestPx = _px;
        _bestDbm = _dBm;
        // still waiting: ACRE2 hasn't sent another request, the time of the first one counts
        if (!_waiting) then { _lastTime = _now };
        GVAR(directQuality) set [_useKey, [_lastTime, _px, _dBm, _signature, [_txPos0, _rxPos0], _duration, _ownDirect]];
    };

    // how far the radios have moved since the last request
    private _moved = if (_lastEnds isEqualTo []) then { 1e6 } else { ((_lastEnds select 0) distance _txPos0) max ((_lastEnds select 1) distance _rxPos0) };
    private _directFirst = _txPos0 distance _rxPos0 < DIRECT_FIRST_DISTANCE || { _lastPx > 0 && { _moved < LEG_MAX_MOVE } };
    if (_directFirst) then { _this call _fnc_direct };
    if (_bestPx >= DIRECT_GOOD) exitWith { [_bestPx, _bestDbm] };

    // ask for both legs of the first MAX_RELAYS usable relays: [relay ID, dBm of leg 1, dBm of leg 2, relay]
    private _asked = [];
    private _nextWaiting = false;
    {
        _x params ["_class", "", "_index", "_relayAntennaData"];
        private _relay = _relays select _index;

        // enough; relays that haven't had their turn yet can still follow
        if (count _asked >= MAX_RELAYS) exitWith { _nextWaiting = NO_CONTACT_TIME > 0 && { _class < 2 } };

        // late: this one asks ACRE2 for the radios and their state
        if !([_relay, _rxId, _txId] call FUNC(isRelayUsable)) then { continue };

        _relayAntennaData params ["_relayPos", "_relayDir", "_relayAntenna"];
        private _relayKey = _relay get "id";

        // leg 1: transmitter -> relay, one value per transmitter antenna
        private _leg1 = [];
        {
            _x params ["_antenna", "", "_pos", "_dir"];
            _leg1 pushBack ([
                format ["acrex_relay_%1_%2_%3", _txId, _forEachIndex, _relayKey],
                _pos, _dir, _antenna,
                _relayPos, _relayDir, _relayAntenna,
                _frequency, _power
            ] call FUNC(calcLeg));
        } forEach _txAntennas;

        // leg 2: relay -> receiver, one value per receiver antenna
        private _relayPower = [_relay] call FUNC(getRelayPower);
        private _leg2 = [];
        {
            _x params ["_antenna", "", "_pos", "_dir"];
            _leg2 pushBack ([
                format ["acrex_relay_%1_%2_%3", _relayKey, _rxId, _forEachIndex],
                _relayPos, _relayDir, _relayAntenna,
                _pos, _dir, _antenna,
                _frequency, _relayPower
            ] call FUNC(calcLeg));
        } forEach _rxAntennas;

        _asked pushBack [_relayKey, _leg1, _leg2, _relay];
    } forEach _candidates;

    if (!_directFirst) then {
        // too weak before and a relay has contact: not every time
        private _retry = if (_moved < DIRECT_MOVED && { _lastSignature isEqualTo _signature }) then {
            ((_duration * DIRECT_RETRY_FACTOR) max DIRECT_RETRY_MIN) min DIRECT_RETRY_MAX
        } else {
            ((_duration * DIRECT_CHANGED_FACTOR) max DIRECT_CHANGED_MIN) min DIRECT_RETRY_MAX
        };
        if (
            _lastDbm != SIGNAL_PENDING
            && { _now - _lastTime < _retry }
            && { _asked findIf { (_x select 0) isEqualTo _inUse } > -1 }
        ) then {
            _bestDbm = _lastDbm;
        } else {
            _this call _fnc_direct;
        };
    };

    private _pending = false;
    private _contact = false;
    private _best = "";
    {
        _x params ["_relayKey", "_leg1", "_leg2", "_relay"];

        // the best antenna; values still being calculated don't count yet
        _leg1 = _leg1 select { _x != SIGNAL_PENDING };
        _leg2 = _leg2 select { _x != SIGNAL_PENDING };
        if (_leg1 isEqualTo [] || { _leg2 isEqualTo [] }) then { _pending = true; continue };

        private _relayRadio = ([_relay] call FUNC(getRelayRadios)) param [0, ""];
        private _px1 = [selectMax _leg1, [_relayRadio, _rxId] select (_relayRadio isEqualTo "")] call FUNC(dbmToPx);
        private _px2 = [selectMax _leg2, _rxId] call FUNC(dbmToPx);
        private _px = _px1 min _px2;

        if (_px <= 0) then {
            GVAR(noContact) set [format ["%1|%2", _useKey, _relayKey], [_now]];
            if (_relayKey isEqualTo _inUse) then { GVAR(relayInUse) deleteAt _useKey };
            continue
        };
        _contact = true;

        if (_px > _bestPx) then {
            _bestPx = _px;
            _best = _relayKey;

            // the dBm the receiver would need for this quality
            ([_rxId] call FUNC(getSensitivity)) params ["_min", "_max"];
            _bestDbm = _min + _px * (_max - _min);
        };
    } forEach _asked;

    if (_best isNotEqualTo "") then {
        GVAR(relayInUse) set [_useKey, [_now, _best]];
        if (GVAR(trackRelayUse)) then { GVAR(lastRelayUse) set [_useKey, _best]; };
    };

    // nothing to hear yet, but a relay may still carry it: one being calculated, or one of the next
    if (_bestPx <= 0 && { _pending || { !_contact && _nextWaiting } }) exitWith { [0, SIGNAL_PENDING] };

    [_bestPx, _bestDbm]
};

// the last result per radio pair: [quality, dBm, relay ID or "", time]
if (GVAR(trackRelayUse)) then {
    GVAR(lastSignal) set [_useKey, [_signal param [0, 0], _signal param [1, SIGNAL_PENDING], GVAR(lastRelayUse) getOrDefault [_useKey, ""], diag_tickTime]];
};

_signal
