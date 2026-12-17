#include "..\script_component.hpp"

/*
* Author: Zorn
* What a check of the relay network has found (acrex_relay_fnc_runNetworkCheck), for the player to read.
* Direct: each relay with how well both sides receive each other. Chained: the relays it reaches better over others than directly, with the
* best way there and the quality at its end, found as for a transmission (acrex_relay_fnc_findBestWay).
*
* Arguments:
* 0: Check <HASHMAP>
* 1: Over other relays <BOOL>
*
* Return Value:
* [[fine <BOOL>, text <STRING>, relay ID (-1: a heading or note) <NUMBER>, values: direct [quality there, quality back], chained
* [quality, IDs of the way]], ...] <ARRAY>
*
* Example:
* [_check, false] call acrex_relay_fnc_getNetworkFindings
*
* Public: No
*/

params ["_check", "_chained"];

private _relays = call FUNC(getRelays);
private _fnc_relay = { private _id = _this; _relays param [_relays findIf { (_x get "id") == _id }, createHashMap] };
private _fnc_name = { private _relay = _this call _fnc_relay; if (count _relay == 0) then { "?" } else { [_relay] call FUNC(getCheckName) } };
private _radios = _check get "radios";
private _findings = [];
if (_radios isEqualTo []) then { _findings pushBack [false, localize LSTRING(network_noRadio), -1, []] };

{
    _x params ["_radio", "_frequency", "_reach"];
    private _index = _forEachIndex;
    // a player can carry several and has to know which one it is about
    if (count _radios > 1 || { (_check get "object") isKindOf "CAManBase" }) then {
        _findings pushBack [true, format ["%1, %2 MHz", getText (configFile >> "CfgWeapons" >> ([_radio] call acre_api_fnc_getBaseRadio) >> "displayName"), _frequency toFixed 3], -1, []];
    };

    // [relay ID, quality there, quality back, dBm there, dBm back]; judged by the radio at the receiving end
    private _direct = _reach apply {
        _x params ["_id", "_forwards"];
        private _fnc_dBm = { private _way = _this; private _legs = _check get "legs"; (_legs select (_legs findIf { (_x select 0) == _index && { (_x select 1) == _id && { (_x select 2) isEqualTo _way } } })) select 6 };
        private _out = "out" call _fnc_dBm;
        private _in = "in" call _fnc_dBm;
        [_id, [_out, [_forwards, _radio] select (_forwards isEqualTo "")] call FUNC(dbmToPx), [_in, _radio] call FUNC(dbmToPx), _out, _in]
    };

    private _found = [];
    if (_chained) then {
        if !(CHAINS_ON) exitWith { _findings pushBack [false, localize LSTRING(network_noChains), -1, []] };
        private _entries = _direct apply { [_x select 1, true] };
        private _none = _direct apply { [0, true] };
        private _links = _reach apply {
            private _from = _x select 0;
            private _there = [];
            {
                _x params ["_to", "_forwards"];
                if (_to == _from) then { continue };
                private _px = [[_from, _to, _frequency] call FUNC(getLink), [_forwards, _radio] select (_forwards isEqualTo "")] call FUNC(dbmToPx);
                if (_px > 0) then { _there pushBack [_forEachIndex, _px, true] };
            } forEach _reach;
            _there
        };
        {
            _x params ["_id", "_directPx"];
            // only this one counts as the end. It is a relay on the way like the others, but what arrives there has not gone through it yet
            private _exits = +_none;
            _exits set [_forEachIndex, [1, true]];
            ([_entries, _exits, _links, round SET(maxRelays)] call FUNC(findBestWay)) params ["_total", "_way"];
            if (count _way < 2) then { continue };
            private _px = _total / ([1, 1] call FUNC(applyLoss));
            if (_px <= _directPx) then { continue };
            private _ids = _way apply { (_reach select _x) select 0 };
            private _over = (_ids select [0, count _ids - 1]) apply { _x call _fnc_name };
            _found pushBack [_px, _forEachIndex, [true, format [localize LSTRING(network_chained), _id call _fnc_name, _over joinString ", ", round (100 * _px), "%"], _id, [_px, _ids]]];
        } forEach _direct;
    } else {
        {
            _x params ["_id", "_there", "_back", "_dBmThere", "_dBmBack"];
            if (_there <= 0 && { _back <= 0 }) then { continue };
            private _fnc_word = { params ["_px", "_words"]; localize (_words select ([[1, 2] select (_px >= QUALITY_GOOD), 0] select (_px <= 0))) };
            private _fnc_dBm = { params ["_px", "_dBm"]; [str round _dBm, "-"] select (_px <= 0) };
            private _text = format [localize LSTRING(network_direct), _id call _fnc_name,
                [_back, [LSTRING(network_youNone), LSTRING(network_youWeak), LSTRING(network_youGood)]] call _fnc_word,
                [_there, [LSTRING(network_itNone), LSTRING(network_itWeak), LSTRING(network_itGood)]] call _fnc_word,
                [_back, _dBmBack] call _fnc_dBm, [_there, _dBmThere] call _fnc_dBm];
            // sorted by the worse direction: that one decides whether a contact works. No array as the first one, sort doesn't look into it
            _found pushBack [_there min _back, _there max _back, _forEachIndex, [_there > 0 && { _back > 0 }, _text, _id, [_there, _back]]];
        } forEach _direct;
    };
    _found sort false;
    _findings append (_found apply { _x select -1 });
    if (_found isEqualTo [] && { !_chained || { CHAINS_ON } }) then { _findings pushBack [false, localize ([LSTRING(network_noDirect), LSTRING(network_noChained)] select _chained), -1, []] };
} forEach _radios;

_findings
