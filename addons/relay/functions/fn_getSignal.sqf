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
* To spare ACRE2's extension, leg 2 is only calculated when leg 1 is known and better than the best signal so far,
* and relays further than MAX_LEG_DISTANCE from either radio are left out.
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
    private _direct = _this call GVAR(directSignalFunc);
    _direct params [ ["_bestPx", 0], ["_bestDbm", SIGNAL_PENDING] ];

    if (GVAR(trackRelayUse)) then { GVAR(lastRelayUse) set [_useKey, ""]; };

    if !(SET(enabled)) exitWith { _direct };

    private _relays = (call FUNC(getRelays)) select { _x get "active" && { alive (_x get "object") } };
    if (_relays isEqualTo []) exitWith { _direct };

    private _txAntennas = [_txId] call FUNC(getAntennas);
    private _rxAntennas = [_rxId] call FUNC(getAntennas);
    if (_txAntennas isEqualTo [] || { _rxAntennas isEqualTo [] }) exitWith { _direct };

    private _txPos0 = (_txAntennas select 0) select 2;
    private _rxPos0 = (_rxAntennas select 0) select 2;
    private _pending = false;

    {
        private _relay = _x;
        private _relayKey = _relay get "id";
        ([_relay] call FUNC(getRelayAntenna)) params ["_relayPos", "_relayDir", "_relayAntenna"];

        // too far away for either leg: not worth asking the extension
        if (_txPos0 distance _relayPos > MAX_LEG_DISTANCE || { _relayPos distance _rxPos0 > MAX_LEG_DISTANCE }) then { continue };

        // after the distance: this one asks ACRE2 for the radios and their state
        if !([_relay, _rxId, _txId] call FUNC(isRelayUsable)) then { continue };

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

        // the best antenna; values still being calculated don't count yet
        _leg1 = _leg1 select { _x != SIGNAL_PENDING };
        if (_leg1 isEqualTo []) then { _pending = true; continue };

        private _relayRadio = ([_relay] call FUNC(getRelayRadios)) param [0, ""];
        private _px1 = [selectMax _leg1, [_relayRadio, _rxId] select (_relayRadio isEqualTo "")] call FUNC(dbmToPx);

        // the relay doesn't hear the transmitter, or can't beat the best so far: leg 2 isn't needed
        if (_px1 <= _bestPx) then { continue };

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

        _leg2 = _leg2 select { _x != SIGNAL_PENDING };
        if (_leg2 isEqualTo []) then { _pending = true; continue };

        private _px2 = [selectMax _leg2, _rxId] call FUNC(dbmToPx);
        private _px = _px1 min _px2;

        if (_px > _bestPx) then {
            _bestPx = _px;

            // the dBm the receiver would need for this quality
            ([_rxId] call FUNC(getSensitivity)) params ["_min", "_max"];
            _bestDbm = _min + _px * (_max - _min);

            if (GVAR(trackRelayUse)) then { GVAR(lastRelayUse) set [_useKey, _relayKey]; };
        };
    } forEach _relays;

    // nothing to hear yet, but a relay may still carry it
    if (_pending && { _bestPx <= 0 }) exitWith { [0, SIGNAL_PENDING] };

    [_bestPx, _bestDbm]
};

// the last result per radio pair: [quality, dBm, relay ID or "", time]
if (GVAR(trackRelayUse)) then {
    GVAR(lastSignal) set [_useKey, [_signal param [0, 0], _signal param [1, SIGNAL_PENDING], GVAR(lastRelayUse) getOrDefault [_useKey, ""], diag_tickTime]];
};

_signal
