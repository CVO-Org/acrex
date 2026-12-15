#include "..\script_component.hpp"

/*
* Author: Zorn
* Looks for the best way from a transmitter over relays to a receiver: transmitter -> relay -> ... -> relay -> receiver,
* with at most as many relays as the setting "Relays per transmission" allows. The quality of a way is that of its
* weakest leg, each judged by the receiving end; the best way is the one whose weakest leg is the strongest, and with the
* same quality the one with fewer relays. No relay comes twice: a detour back to a relay never makes a way better.
*
* The links between the relays come from this client's map (acrex_relay_fnc_checkLinks). Only the two ends are asked for
* here, and with the multipath model only those of the best way: the others are judged by the fast model LOS Simple until
* it is their turn. So relays LOS Simple finds no contact for are no ends of a chain, unless acrex_relay_fnc_getSignal has
* asked for that leg as a single relay.
* The best way can also be a single relay; acrex_relay_fnc_getSignal then treats it as one.
*
* A chain in use is looked for again every CHAIN_PLAN_INTERVAL seconds, and at once when it breaks (a relay switched off,
* destroyed, ...). In between only its two ends are kept up to date.
*
* Arguments:
* 0: Relays that are switched on and not destroyed <ARRAY of HASHMAPs>
* 1: Frequency in MHz <NUMBER>
* 2: Transmit power in mW <NUMBER>
* 3: Receiving radio ID <STRING>
* 4: Transmitting radio ID <STRING>
* 5: Antennas of the receiving radio (acrex_relay_fnc_getAntennas) <ARRAY>
* 6: Antennas of the transmitting radio <ARRAY>
*
* Return Value:
* [quality 0..1, relay IDs from the transmitter to the receiver, a better way may be found once values being calculated
* are there <BOOL>] <ARRAY>
*
* Example:
* [call acrex_relay_fnc_getRelays, 60, 5000, "acre_prc152_id_2", "acre_prc152_id_1", _rxAntennas, _txAntennas] call acrex_relay_fnc_getChain
*
* Public: No
*/

params ["_relays", "_frequency", "_power", "_rxId", "_txId", "_rxAntennas", "_txAntennas"];

[_frequency] call FUNC(requestLinks);

private _now = diag_tickTime;
private _useKey = _txId + ">" + _rxId;
(GVAR(chains) getOrDefault [_useKey, [-1e6, [], -1e6]]) params ["", "_path", "_planned"];

// a leg as quality at the receiving end, -1 while unknown. A relay without a radio counts as the receiver's radio
private _fnc_quality = {
    params ["_leg", "_radio"];
    _leg = _leg select { _x != SIGNAL_PENDING };
    if (_leg isEqualTo []) exitWith { -1 };
    [selectMax _leg, [_radio, _rxId] select (_radio isEqualTo "")] call FUNC(dbmToPx)
};
// a relay that can be part of the chain: [ID, radio, relay], or []
private _fnc_node = {
    params ["_relay"];
    private _radio = [_relay, _frequency, _rxId, _txId] call FUNC(getForwardRadio);
    if (isNil "_radio") exitWith { [] };
    [_relay get "id", _radio, _relay]
};
// asks for the legs of both ends: [quality transmitter -> first relay, quality last relay -> receiver]
private _fnc_askEnds = {
    params ["_first", "_last"];
    _first params ["_firstId", "_firstRadio", "_firstRelay"];
    _last params ["_lastId", "", "_lastRelay"];
    [
        [[_txId, _txAntennas, _firstId, [_firstRelay] call FUNC(getRelayAntenna), true, _frequency, _power] call FUNC(calcRelayLeg), _firstRadio] call _fnc_quality,
        [[_rxId, _rxAntennas, _lastId, [_lastRelay] call FUNC(getRelayAntenna), false, _frequency, [_lastRelay] call FUNC(getRelayPower)] call FUNC(calcRelayLeg), _rxId] call _fnc_quality
    ]
};

// the one in use, or that there was none a moment ago
private _recent = _now - _planned < CHAIN_PLAN_INTERVAL;
if (_recent && { _path isEqualTo [] }) exitWith { [0, [], false] };
private _px = 0;
if (_recent) then {
    private _ids = _relays apply { _x get "id" };
    private _members = _path apply {
        private _index = _ids find _x;
        if (_index == -1) then { [] } else { [_relays select _index] call _fnc_node }
    };
    if !([] in _members) then {
        private _values = [_members select 0, _members select -1] call _fnc_askEnds;
        for "_i" from 1 to (count _path - 1) do {
            _values pushBack ([[[_path select (_i - 1), _path select _i, _frequency] call FUNC(getLink)], (_members select _i) select 1] call _fnc_quality);
        };
        _px = selectMin _values;
    };
};
if (_px > 0) exitWith {
    (GVAR(chains) get _useKey) set [0, _now];
    [_px, _path, false]
};

// ---------------------------------------------------------------- the search
private _nodes = (_relays apply { [_x] call _fnc_node }) select { _x isNotEqualTo [] };
if (_nodes isEqualTo []) exitWith {
    GVAR(chains) set [_useKey, [_now, [], _now]];
    [0, [], false]
};

private _useEstimate = acre_sys_signal_signalModel == MULTIPATH_MODEL;

// a leg value that can still be trusted although nobody keeps it up to date
private _fnc_fresh = {
    params ["_legId", "_mW", "_from", "_to"];
    (GVAR(legs) getOrDefault [_legId, []]) params [["_dBm", SIGNAL_PENDING], "", "", ["_received", -1e6], ["_signature", []], ["_ends", []], ["_duration", 0]];
    if (_signature isEqualTo [] || { [_signature select 0, _signature select 1, _signature select 4] isNotEqualTo [_frequency, _mW, acre_sys_signal_signalModel] }) exitWith { SIGNAL_PENDING };

    private _age = _now - _received;
    private _maxAge = CHAIN_FRESH;
    // dead and slow: acrex_relay_fnc_calcLeg doesn't ask again that soon, so waiting for a new value would be in vain
    private _slow = _dBm < LEG_DEAD && { _duration > SLOW_REQUEST };
    if (_slow) then { _maxAge = _maxAge max ((_duration * LEG_DEAD_REFRESH) min LEG_DEAD_REFRESH_MAX) };
    if (_slow && { _age < (_duration * LEG_DEAD_MOVED) min LEG_DEAD_MOVED_MAX }) exitWith { _dBm };

    if (_age > _maxAge || { (_ends select 0) distance _from > DIRECT_MOVED || { (_ends select 1) distance _to > DIRECT_MOVED } }) exitWith { SIGNAL_PENDING };
    _dBm
};

// one end of a chain at every relay near it, by index in _nodes: [quality, real value, worth asking for].
// Unknown counts as 1: it may become the best
private _fnc_ends = {
    params ["_radioId", "_antennas", "_isTx"];
    (_antennas select 0) params ["_antenna0", "", "_pos0", "_dir0"];
    private _ends = _nodes apply { [0, true, false] };

    private _near = [];
    {
        private _data = [_x select 2] call FUNC(getRelayAntenna);
        private _distance = _pos0 distance (_data select 0);
        if (_distance <= MAX_LEG_DISTANCE) then { _near pushBack [_distance, _forEachIndex, _data] };
    } forEach _nodes;
    _near sort true;

    {
        _x params ["", "_index", "_data"];
        (_nodes select _index) params ["_id", "_radio", "_relay"];
        private _judge = [_rxId, _radio] select _isTx;
        private _mW = if (_isTx) then { _power } else { [_relay] call FUNC(getRelayPower) };

        // the other models are as fast as LOS Simple
        if (!_useEstimate) then {
            private _px = [[_radioId, _antennas, _id, _data, _isTx, _frequency, _mW] call FUNC(calcRelayLeg), _judge] call _fnc_quality;
            _ends set [_index, [[_px, 1] select (_px < 0), _px >= 0, false]];
            continue
        };

        _data params ["_relayPos", "_relayDir", "_relayAntenna"];
        private _px = [_antennas apply {
            private _pos = _x select 2;
            private _number = _antennas find _x;
            if (_isTx) then {
                [format ["acrex_relay_%1_%2_%3", _radioId, _number, _id], _mW, _pos, _relayPos] call _fnc_fresh
            } else {
                [format ["acrex_relay_%1_%2_%3", _id, _radioId, _number], _mW, _relayPos, _pos] call _fnc_fresh
            }
        }, _judge] call _fnc_quality;
        if (_px >= 0) then { _ends set [_index, [_px, true, false]]; continue };

        // the same estimates as acrex_relay_fnc_getSignal
        private _dBm = if (_isTx) then {
            [format ["acrex_relay_estimate_%1_%2", _radioId, _id], _pos0, _dir0, _antenna0, _relayPos, _relayDir, _relayAntenna, _frequency, _mW, ESTIMATE_MODEL] call FUNC(calcLeg)
        } else {
            [format ["acrex_relay_estimate_%1_%2", _id, _radioId], _relayPos, _relayDir, _relayAntenna, _pos0, _dir0, _antenna0, _frequency, _mW, ESTIMATE_MODEL] call FUNC(calcLeg)
        };
        _px = [[_dBm], _judge] call _fnc_quality;
        _ends set [_index, [[_px, 1] select (_px < 0), false, _px > 0]];
    } forEach (_near select [0, CHAIN_ENDS]);

    _ends
};
private _entries = [_txId, _txAntennas, true] call _fnc_ends;
private _exits = [_rxId, _rxAntennas, false] call _fnc_ends;

// the links between these relays: per relay [[index of the other one, quality, known], ...], only those with contact.
// Kept until the map changes
private _qualityKey = [
    _frequency,
    [_rxId] call acre_sys_radio_fnc_getRadioBaseClassname,
    _nodes apply { _x select 0 },
    _nodes apply { _x select 1 }
];
(GVAR(linkQuality) getOrDefault [_qualityKey, [-1, []]]) params ["_revision", "_links"];
if (_revision != GVAR(linkRevision)) then {
    _links = _nodes apply {
        private _from = _x select 0;
        private _reached = [];
        {
            _x params ["_to", "_radio"];
            if (_to == _from) then { continue };
            private _px = [[[_from, _to, _frequency] call FUNC(getLink)], _radio] call _fnc_quality;
            if (_px != 0) then { _reached pushBack [_forEachIndex, [_px, 1] select (_px < 0), _px > 0] };
        } forEach _nodes;
        _reached
    };
    GVAR(linkQuality) set [_qualityKey, [GVAR(linkRevision), _links]];
};

// the best way: one more relay per round, as long as that makes a way better. With the argument true only over values
// that are known. Returns [quality, indices in _nodes, every value on it is known]
private _maxRelays = round SET(maxRelays);
private _fnc_search = {
    params ["_knownOnly"];
    // the best way so far from the transmitter to each relay: [quality, indices, known]
    private _ways = _entries apply { [[_x select 0, 0] select (_knownOnly && { !(_x select 1) }), [], _x select 1] };
    { _x set [1, [_forEachIndex]] } forEach _ways;
    private _best = [0, [], true];

    for "_round" from 1 to _maxRelays do {
        {
            _x params ["_px", "_indices", "_known"];
            (_exits select _forEachIndex) params ["_exitPx", "_exitKnown"];
            if (_knownOnly && { !_exitKnown }) then { continue };
            private _total = _px min _exitPx;
            if (_total > (_best select 0)) then { _best = [_total, _indices, _known && _exitKnown] };
        } forEach _ways;
        if (_round == _maxRelays) exitWith {};

        private _next = +_ways;
        private _better = false;
        {
            _x params ["_px", "_indices", "_known"];
            // no way over this relay can beat the best one any more
            if (_px <= (_best select 0)) then { continue };
            {
                _x params ["_to", "_linkPx", "_linkKnown"];
                if (_knownOnly && { !_linkKnown }) then { continue };
                private _through = _px min _linkPx;
                if (_through > ((_next select _to) select 0) && { !(_to in _indices) }) then {
                    _next set [_to, [_through, _indices + [_to], _known && _linkKnown]];
                    _better = true;
                };
            } forEach (_links select _forEachIndex);
        } forEach _ways;
        if (!_better) exitWith {};
        _ways = _next;
    };

    _best
};

private _best = [false] call _fnc_search;
private _pending = !(_best select 2);

// the best way has ends that are only estimated: ask for them, and see what the known values give meanwhile
if (_pending) then {
    private _indices = _best select 1;
    private _first = _indices select 0;
    private _last = _indices select -1;
    if ((_entries select _first) select 2) then {
        (_nodes select _first) params ["_id", "", "_relay"];
        [_txId, _txAntennas, _id, [_relay] call FUNC(getRelayAntenna), true, _frequency, _power] call FUNC(calcRelayLeg);
    };
    if ((_exits select _last) select 2) then {
        (_nodes select _last) params ["_id", "", "_relay"];
        [_rxId, _rxAntennas, _id, [_relay] call FUNC(getRelayAntenna), false, _frequency, [_relay] call FUNC(getRelayPower)] call FUNC(calcRelayLeg);
    };
    _best = [true] call _fnc_search;
};

_best params ["_bestPx", "_indices"];
_path = _indices apply { (_nodes select _x) select 0 };
if (_path isNotEqualTo []) then { [_nodes select (_indices select 0), _nodes select (_indices select -1)] call _fnc_askEnds };

// still waiting for values: look again at the next request
GVAR(chains) set [_useKey, [_now, _path, [_now, -1e6] select _pending]];

[_bestPx, _path, _pending]
