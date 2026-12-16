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
* Each relay costs a share of the quality (acrex_relay_fnc_applyLoss), which counts when the best way is chosen. The dBm are those of the
* strongest way without that loss: they decide whether a radio's squelch opens, so the loss never cuts a transmission off.
* Over several relays (setting "Relays per transmission") acrex_relay_fnc_getChain looks for the best way; it is used when
* it is better than the direct path and every single relay. With the setting at 1 this function works as if there were
* no chains.
*
* ACRE2's extension calculates one signal after the other, so relays must not hold up the direct signal:
*   - at most MAX_RELAYS relays per radio pair: the one in use, then the shortest way over the relay. Only when none of
*     them has contact, the next ones get their turn (NO_CONTACT_TIME)
*   - no relay when the direct signal is good (DIRECT_GOOD, or as good as one over a relay can be), and none that is further than
*     MAX_LEG_DISTANCE from either radio
*   - the direct signal is asked for first when the radios are close or heard each other directly before, otherwise the
*     relays first: a direct path behind hills can take long and would hold them up
*   - while a relay carries the contact, a direct signal that is too weak is only asked for now and then (DIRECT_RETRY_*)
*   - with the multipath model, which can take seconds, the fast model LOS Simple is asked first. Relays it finds no
*     contact for come last, and not at all while a better relay has contact; a direct path without contact then only once, and
*     again after a radio has moved (DIRECT_HIDDEN_*). Its
*     values only decide what to ask for, they are never the result
*   - relays that LOS Simple rejects: one request at a time on this machine, and a pause after a slow one (REJECTED_*)
*   - both legs are asked for at the same time, and kept while nobody moves (acrex_relay_fnc_calcLeg)
*   - a chain with contact counts like a relay with contact: nothing slow is asked for that can't be better
* Which frequencies a relay forwards, and over which of its radios: acrex_relay_fnc_getForwardRadio. Its power and
* sensitivity are those of that radio. When no relay forwards the frequency, there is only the direct signal.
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
GVAR(lastSignalRequest) = diag_tickTime;

private _signal = _this call {
    if (GVAR(trackRelayUse)) then { GVAR(lastRelayUse) set [_useKey, ""]; };

    if !(SET(enabled)) exitWith { _this call GVAR(directSignalFunc) };

    // the relays that forward this frequency, and the radio each does it over
    private _relays = [];
    private _relayRadios = [];
    {
        private _relayRadio = [_x, _frequency, _rxId, _txId] call FUNC(getForwardRadio);
        if (isNil "_relayRadio") then { continue };
        _relays pushBack _x;
        _relayRadios pushBack _relayRadio;
    } forEach (call FUNC(getRelays));
    if (_relays isEqualTo []) exitWith { _this call GVAR(directSignalFunc) };

    private _txAntennas = [_txId] call FUNC(getAntennas);
    private _rxAntennas = [_rxId] call FUNC(getAntennas);
    if (_txAntennas isEqualTo [] || { _rxAntennas isEqualTo [] }) exitWith { _this call GVAR(directSignalFunc) };

    private _now = diag_tickTime;
    private _txPos0 = (_txAntennas select 0) select 2;
    private _rxPos0 = (_rxAntennas select 0) select 2;
    private _inUse = (GVAR(relayInUse) getOrDefault [_useKey, [0, ""]]) select 1;

    private _useEstimate = acre_sys_signal_signalModel == MULTIPATH_MODEL;

    // [antenna 1, antenna 2, power, id] -> quality the fast model expects, -1 while unknown
    private _fnc_estimate = {
        params ["_from", "_to", "_mW", "_id"];
        _from params ["_fromPos", "_fromDir", "_fromAntenna"];
        _to params ["_toPos", "_toDir", "_toAntenna"];
        private _dBm = [_id, _fromPos, _fromDir, _fromAntenna, _toPos, _toDir, _toAntenna, _frequency, _mW, ESTIMATE_MODEL] call FUNC(calcLeg);
        if (_dBm == SIGNAL_PENDING) exitWith { -1 };
        [_dBm, _rxId] call FUNC(dbmToPx)
    };
    (_txAntennas select 0) params ["_txAntenna0", "", "", "_txDir0"];
    (_rxAntennas select 0) params ["_rxAntenna0", "", "", "_rxDir0"];
    private _txEnd = [_txPos0, _txDir0, _txAntenna0];
    private _rxEnd = [_rxPos0, _rxDir0, _rxAntenna0];

    // the order to ask in: [0: in use, 1: by distance, 2: had no contact, the longest ago first; 3 and 4: the same as 1
    //                       and 2 for relays the fast model rejects; value; index; antenna; expected quality]
    private _candidates = [];
    {
        private _antenna = [_x, _relayRadios select _forEachIndex] call FUNC(getRelayAntenna);
        private _distance1 = _txPos0 distance (_antenna select 0);
        private _distance2 = (_antenna select 0) distance _rxPos0;

        // too far away for either leg: not worth asking the extension
        if (_distance1 > MAX_LEG_DISTANCE || { _distance2 > MAX_LEG_DISTANCE }) then { continue };

        private _id = _x get "id";
        private _noContact = (GVAR(noContact) getOrDefault [format ["%1|%2", _useKey, _id], [-1e6]]) select 0;
        private _expected = 1;
        if (_useEstimate) then {
            private _expected1 = [_txEnd, _antenna, _power, format ["acrex_relay_estimate_%1_%2", _txId, _id]] call _fnc_estimate;
            private _expected2 = [_antenna, _rxEnd, [_x, _relayRadios select _forEachIndex] call FUNC(getRelayPower), format ["acrex_relay_estimate_%1_%2", _id, _rxId]] call _fnc_estimate;
            _expected = _expected1 min _expected2;
        };
        _candidates pushBack (switch (true) do {
            case (_id isEqualTo _inUse): { [0, 0, _forEachIndex, _antenna, _expected] };
            case (_now - _noContact < NO_CONTACT_TIME): { [[2, 4] select (_expected == 0), _noContact, _forEachIndex, _antenna, _expected] };
            case (_expected == 0): { [3, _distance1 + _distance2, _forEachIndex, _antenna, _expected] };
            default { [1, _distance1 + _distance2, _forEachIndex, _antenna, _expected] };
        });
    } forEach _relays;
    // a chain can do without a relay that is close enough to both ends
    private _chains = CHAINS_ON && { count _relays > 1 };
    if (_candidates isEqualTo [] && { !_chains }) exitWith { _this call GVAR(directSignalFunc) };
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
    private _directKnown = _lastPx > 0 && { _moved < LEG_MAX_MOVE };
    private _directExpected = 1;
    if (_useEstimate && { _ownDirect && { !_directKnown } }) then {
        _directExpected = [_txEnd, _rxEnd, _power, format ["acrex_relay_estimate_%1_%2", _txId, _rxId]] call _fnc_estimate;
    };
    private _directFirst = _directKnown || { _directExpected > 0 && { _txPos0 distance _rxPos0 < DIRECT_FIRST_DISTANCE } };
    if (_directFirst) then { _this call _fnc_direct };
    if (_bestPx >= (DIRECT_GOOD min ([1, 1] call FUNC(applyLoss)))) exitWith { [_bestPx, _bestDbm] };

    private _chain = [0, [], false, 0];
    if (_chains) then { _chain = [_relays, _frequency, _power, _rxId, _txId, _rxAntennas, _txAntennas, _relayRadios] call FUNC(getChain) };
    _chain params ["_chainPx", "_chainPath", "_chainPending", "_chainStrongest"];

    // ask for both legs of the first MAX_RELAYS relays: [relay ID, dBm of leg 1, dBm of leg 2, its radio, rejected]
    private _asked = [];
    private _nextWaiting = false;
    private _pending = false;

    // relays the fast model rejects: one request at a time, behind no direct signal (its time would count as theirs)
    GVAR(rejected) params ["_openId", "_openSince", "_slowTime", "_slowEnd", "_slowPos"];
    private _pause = _slowTime * ([REJECTED_PAUSE, REJECTED_PAUSE_MOVED] select (_slowPos distance getPosASL acre_player >= DIRECT_MOVED));
    // not worth holding the transmission back for
    private _limited = _now - _slowEnd < _pause
        || { _openId isNotEqualTo "" && { _now - _openSince > REJECTED_SLOW } }
        || { _waiting && { _now - _lastTime > REJECTED_SLOW } };
    private _askRejected = [ASK_REJECTED, ASK_NEVER] select (_limited || _waiting);

    // a relay in use, or one the fast model finds contact for, is asked and hasn't failed yet; or a chain
    private _hopeful = _chainPx > 0 || _chainPending;
    {
        _x params ["_class", "", "_index", "_relayAntennaData", "_expected"];
        private _relay = _relays select _index;

        // the fast model hasn't answered yet: that takes a moment only, don't risk a slow request
        if (_expected < 0 && { _class > 0 }) then { _pending = true; continue };

        // a relay without much hope can hold up everything: only when the better ones have failed
        if (_expected == 0 && { _class > 0 && { _hopeful } }) then { _nextWaiting = _nextWaiting || { _class == 3 && { !_limited } }; continue };

        // enough; relays that haven't had their turn yet can still follow. Rejected ones have their own places: they can wait
        // long for their request and must not keep a better relay out, nor the other way round
        private _rejected = _expected == 0 && { _class > 0 };
        if ({ (_x select 4) isEqualTo _rejected } count _asked >= MAX_RELAYS) then {
            _nextWaiting = _nextWaiting || { _class == 1 || { _class == 3 && { !_limited } } };
            continue
        };

        private _relayRadio = _relayRadios select _index;
        private _relayKey = _relay get "id";
        private _ask = [ASK_ALWAYS, _askRejected] select _rejected;

        // transmitter -> relay, and relay -> receiver
        private _leg1 = [_txId, _txAntennas, _relayKey, _relayAntennaData, true, _frequency, _power, _ask] call FUNC(calcRelayLeg);
        private _leg2 = [_rxId, _rxAntennas, _relayKey, _relayAntennaData, false, _frequency, [_relay, _relayRadio] call FUNC(getRelayPower), _ask] call FUNC(calcRelayLeg);

        _asked pushBack [_relayKey, _leg1, _leg2, _relayRadio, _rejected];
        if (_class < 2) then { _hopeful = true };
    } forEach _candidates;

    // a direct path that is probably dead and slow: not while a relay may get contact, and seldom while one has it
    private _skipDirect = _directExpected <= 0 && { _hopeful || { _directExpected < 0 } };
    if (_skipDirect) then {
        _bestDbm = _lastDbm;

        // a relay carries the contact: now there is time to find out whether the direct signal is better after all
        private _changed = _lastDbm == SIGNAL_PENDING || { _moved >= DIRECT_MOVED || { _lastSignature isNotEqualTo _signature } };
        private _pause = ((_duration * DIRECT_RETRY_FACTOR) max DIRECT_RETRY_MIN) min DIRECT_HIDDEN_MAX;
        if (_directExpected == 0 && { _changed && { !_waiting && { _now - _lastTime >= _pause } } }) then {
            private _carried = _chainPx;
            {
                _x params ["", "_leg1", "_leg2", "_relayRadio"];
                // pending ones are lower than any signal
                private _px1 = [selectMax _leg1, [_relayRadio, _rxId] select (_relayRadio isEqualTo "")] call FUNC(dbmToPx);
                private _px2 = [selectMax _leg2, _rxId] call FUNC(dbmToPx);
                _carried = _carried max ([_px1 min _px2, 1] call FUNC(applyLoss));
            } forEach _asked;
            private _speed = selectMax ([_txAntennas, _rxAntennas] apply { vectorMagnitude velocity vehicle ((_x select 0) select 1) });
            if (_carried > 0 && { _carried < DIRECT_GOOD && { _speed * (_duration max DIRECT_HIDDEN_TIME) < DIRECT_HIDDEN_MOVE } }) then { _this call _fnc_direct };
        };
    };
    if (_directExpected < 0) then { _pending = true };

    if (!_directFirst && { !_skipDirect }) then {
        // too weak before and a relay has contact: not every time
        private _retry = if (_moved < DIRECT_MOVED && { _lastSignature isEqualTo _signature }) then {
            ((_duration * DIRECT_RETRY_FACTOR) max DIRECT_RETRY_MIN) min DIRECT_RETRY_MAX
        } else {
            ((_duration * DIRECT_CHANGED_FACTOR) max DIRECT_CHANGED_MIN) min DIRECT_RETRY_MAX
        };
        if (
            _lastDbm != SIGNAL_PENDING
            && { _now - _lastTime < _retry }
            && { _chainPx > 0 || { _asked findIf {
                // the relay in use, with both legs known
                (_x select 0) isEqualTo _inUse
                && { (_x select 1) findIf { _x != SIGNAL_PENDING } > -1 && { (_x select 2) findIf { _x != SIGNAL_PENDING } > -1 } }
            } > -1 } }
        ) then {
            _bestDbm = _lastDbm;
        } else {
            _this call _fnc_direct;
        };
    };

    private _contact = _chainPx > 0;
    private _best = "";
    // quality of the strongest way, without the loss
    private _strongest = _bestPx max _chainStrongest;
    private _directPx = _bestPx;
    {
        _x params ["_relayKey", "_leg1", "_leg2", "_relayRadio", "_rejected"];

        // the best antenna; values still being calculated don't count yet
        _leg1 = _leg1 select { _x != SIGNAL_PENDING };
        _leg2 = _leg2 select { _x != SIGNAL_PENDING };
        if (_leg1 isEqualTo [] || { _leg2 isEqualTo [] }) then { _pending = _pending || { !(_rejected && _limited) }; continue };

        private _px1 = [selectMax _leg1, [_relayRadio, _rxId] select (_relayRadio isEqualTo "")] call FUNC(dbmToPx);
        private _px2 = [selectMax _leg2, _rxId] call FUNC(dbmToPx);
        private _px = _px1 min _px2;

        if (_px <= 0) then {
            GVAR(noContact) set [format ["%1|%2", _useKey, _relayKey], [_now]];
            if (_relayKey isEqualTo _inUse) then { GVAR(relayInUse) deleteAt _useKey };
            continue
        };
        _contact = true;
        _strongest = _strongest max _px;

        private _total = [_px, 1] call FUNC(applyLoss);
        if (_total > _bestPx) then {
            _bestPx = _total;
            _best = _relayKey;
        };
    } forEach _asked;

    // the best way over the relays; it can be a single one that isn't among the first MAX_RELAYS
    if (_chainPx > _bestPx) then {
        _bestPx = _chainPx;
        _best = [_chainPath, _chainPath select 0] select (count _chainPath == 1);
    };

    if (_strongest > _directPx) then {
        // the dBm the receiver would need for this quality
        ([_rxId] call FUNC(getSensitivity)) params ["_min", "_max"];
        _bestDbm = _min + _strongest * (_max - _min);
    };
    if (_best isNotEqualTo "") then {
        if !(_best isEqualType []) then { GVAR(relayInUse) set [_useKey, [_now, _best]] };
        if (GVAR(trackRelayUse)) then { GVAR(lastRelayUse) set [_useKey, _best]; };
    };

    // nothing to hear yet, but a relay may still carry it: one being calculated, or one of the next
    if (_bestPx <= 0 && { _pending || { _chainPending || { !_contact && { _nextWaiting && { NO_CONTACT_TIME > 0 } } } } }) exitWith { [0, SIGNAL_PENDING] };

    [_bestPx, _bestDbm]
};

// the last result per radio pair: [quality, dBm, relay ID or "", time]
if (GVAR(trackRelayUse)) then {
    GVAR(lastSignal) set [_useKey, [_signal param [0, 0], _signal param [1, SIGNAL_PENDING], GVAR(lastRelayUse) getOrDefault [_useKey, ""], diag_tickTime]];
};

_signal
