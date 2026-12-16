#include "..\script_component.hpp"

/*
* Author: Zorn
* Looks for the best way over a chain of relays (acrex_relay_fnc_getChain), only with the given values: asks for nothing.
* Each round adds one relay. The ways of a round all have the same number of relays, so they are compared by their weakest section
* alone; the loss per relay (acrex_relay_fnc_applyLoss) only counts where finished ways of different lengths are compared. A longer way
* to a relay is only kept when its weakest section is better than that of every shorter one. With equal quality the shorter way wins.
*
* Arguments:
* 0: From the transmitter to each relay: [[quality, known, ...], ...] <ARRAY>
* 1: From each relay to the receiver, the same <ARRAY>
* 2: Between the relays, per relay: [[index of the other one, quality, known], ...] <ARRAY>
* 3: Most relays on a way <NUMBER>
* 4: Only over values that are known <BOOL> (default: false)
* 5: Share each relay costs, 0 to 1 <NUMBER> (default: the setting)
*
* Return Value:
* [quality with the loss, indices of the relays, every value on it is known, weakest section of the strongest way, which can be
* another one] <ARRAY>
*
* Example:
* [_entries, _exits, _links, 3] call acrex_relay_fnc_findBestWay
*
* Public: No
*/

params ["_entries", "_exits", "_links", "_maxRelays", ["_knownOnly", false], ["_loss", SET(loss) / 100]];

// the ways of this round, per relay: [weakest section, indices, known]
private _ways = _entries apply { [[_x select 0, 0] select (_knownOnly && { !(_x select 1) }), [], _x select 1] };
{ _x set [1, [_forEachIndex]] } forEach _ways;
// the best weakest section of any way to each relay so far
private _reached = _ways apply { _x select 0 };
private _best = [0, [], true];
private _strongest = 0;

for "_round" from 1 to _maxRelays do {
    {
        _x params ["_px", "_indices", "_known"];
        (_exits select _forEachIndex) params ["_exitPx", "_exitKnown"];
        if (_px <= 0 || { _knownOnly && { !_exitKnown } }) then { continue };
        private _weakest = _px min _exitPx;
        _strongest = _strongest max _weakest;
        private _total = [_weakest, _round, _loss] call FUNC(applyLoss);
        if (_total > (_best select 0)) then { _best = [_total, _indices, _known && _exitKnown] };
    } forEach _ways;
    if (_round == _maxRelays) exitWith {};

    private _next = _ways apply { [0, [], false] };
    private _better = false;
    {
        _x params ["_px", "_indices", "_known"];
        // no way over this relay can be better or stronger than what is there
        if (_px <= _strongest && { ([_px, _round + 1, _loss] call FUNC(applyLoss)) <= (_best select 0) }) then { continue };
        {
            _x params ["_to", "_linkPx", "_linkKnown"];
            if (_knownOnly && { !_linkKnown }) then { continue };
            private _through = _px min _linkPx;
            if (_through > (_reached select _to) && { !(_to in _indices) }) then {
                _next set [_to, [_through, _indices + [_to], _known && _linkKnown]];
                _reached set [_to, _through];
                _better = true;
            };
        } forEach (_links select _forEachIndex);
    } forEach _ways;
    if (!_better) exitWith {};
    _ways = _next;
};

_best + [_strongest]
