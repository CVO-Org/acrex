/*
* Author: Zorn
* Suite: relay chains (issue #10): a transmission over several relays in a row.
* On flat VR everything reaches everything, only weaker with the distance. So all relays send with very little power
* (RELAY_POWER) and stand in a row: T (500 m) R0 (2 km) R1 (2 km) R2 (500 m) B, and R3 beside R1 as a detour. The way
* with the shortest legs is then the best one. The direct signal is replaced by a fixed value (autotest_direct).
* The last tests put radios into the relays: Simple and Tuned (issue #12), and compare the connections of the debug addon's
* coverage map with what a transmission really uses.
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* [["relayChains"]] spawn autotest_fnc_runAll;
*
* Public: No
*/

#define RELAY_POWER 0.01
#define MAX_LINK_TIME 30

[
    ["Setup: two radios and four relays in a row", {
        params ["_ctx"];
        private _ready = [{ ACRE_DATA_SYNCED && { !isNil "ACRE_SERVER_INIT" } && { ACRE_MAP_LOADED } }, 60] call autotest_fnc_waitFor;
        ["ACRE data synced, server init, map loaded", _ready] call autotest_fnc_check;

        call autotest_relay_fnc_reset;
        _ctx set ["objects", []];
        _ctx set ["model", acre_sys_signal_signalModel];
        _ctx set ["maxRelays", acrex_relay_set_maxRelays];
        _ctx set ["directFunc", acrex_relay_directSignalFunc];
        _ctx set ["trackRelayUse", acrex_relay_trackRelayUse];
        _ctx set ["playerPos", getPosASL player];
        if (backpack player isEqualTo "") then {
            player addBackpack "B_AssaultPack_rgr";
            _ctx set ["addedBackpack", true];
        };
        acrex_relay_trackRelayUse = true;
        autotest_direct = [0, -150];
        acrex_relay_directSignalFunc = { autotest_direct };

        private _before = [] call acre_api_fnc_getCurrentRadioList;
        for "_i" from 1 to 2 do { player addItemToBackpack "ACRE_PRC152" };
        private _fnc_new = { (([] call acre_api_fnc_getCurrentRadioList) - _this) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" } };
        [{ count ((_this select 0) call (_this select 1)) >= 2 }, 30, [_before, _fnc_new]] call autotest_fnc_waitFor;
        private _radios = _before call _fnc_new;
        _ctx set ["radios", _radios];
        ["two PRC-152 with IDs", count _radios, 2] call autotest_fnc_checkEqual;
        if (count _radios < 2) exitWith { autotest_endSuite = format ["only %1 of 2 radios", count _radios] };
        _radios params ["_tx", "_rx"];

        {
            _x params ["_radio", "_pos"];
            private _holder = objNull;
            isNil {
                _holder = createVehicle ["GroundWeaponHolder", _pos, [], 0, "CAN_COLLIDE"];
                _holder addItemCargoGlobal [_radio, 1];
                player removeItem _radio;
            };
            (_ctx get "objects") pushBack _holder;
            private _moved = [{ private _o = [_this select 0] call acre_sys_radio_fnc_getRadioObject; !isNil "_o" && { _o isEqualTo (_this select 1) } }, 20, [_radio, _holder]] call autotest_fnc_waitFor;
            [format ["%1 lies on the ground", _radio], _moved] call autotest_fnc_check;
        } forEach [[_tx, [1500, 3000, 0]], [_rx, [6500, 3000, 0]]];
        autotest_frequency = ([_tx, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "frequencyTX";

        // a limit, and the time until the setting has arrived
        autotest_fnc_setMax = {
            params ["_max"];
            ["acrex_relay_set_maxRelays", _max, 0, "server"] call CBA_settings_fnc_set;
            [{ round acrex_relay_set_maxRelays == _this }, 5, _max] call autotest_fnc_waitFor
        };

        // loss per relay in percent, and the time until the setting has arrived
        autotest_fnc_setLoss = {
            params ["_loss"];
            ["acrex_relay_set_loss", _loss, 0, "server"] call CBA_settings_fnc_set;
            [{ round acrex_relay_set_loss == _this }, 5, _loss] call autotest_fnc_waitFor
        };
        // these tests compare with the weakest section; the loss has its own ones
        _ctx set ["loss", acrex_relay_set_loss];
        [0] call autotest_fnc_setLoss;

        // until the map of the relays has looked at every change and has all its answers: [done, seconds]
        autotest_fnc_settle = {
            private _start = diag_tickTime;
            uiSleep 1.3;
            private _done = [{ count acrex_relay_linkMoving == 0 && { acrex_relay_linkQueue isEqualTo [] && { acrex_relay_linkOpen isEqualTo [] && { acrex_relay_linkRejected isEqualTo [] } } } }, MAX_LINK_TIME] call autotest_fnc_waitFor;
            [_done, diag_tickTime - _start]
        };

        // unscheduled, as ACRE2 calls it
        autotest_fnc_ask = {
            private _args = _this;
            private _answer = [];
            isNil { _answer = _args call acrex_relay_fnc_getSignal };
            _answer
        };

        // the signal as ACRE2 asks for it every 0.2 s: [signal, relay ID, list of IDs or ""]
        autotest_fnc_measure = {
            params ["_tx", "_rx", ["_mW", RELAY_POWER]];
            private _args = [autotest_frequency, _mW, _rx, _tx];
            _args call autotest_fnc_ask;
            call autotest_fnc_settle;
            private _result = [0, -992];
            for "_i" from 1 to 15 do {
                _result = _args call autotest_fnc_ask;
                uiSleep 0.2;
            };
            private _used = acrex_relay_lastRelayUse getOrDefault [_tx + ">" + _rx, "?"];
            [format ["%1 mW, limit %2: %3 over %4", _mW, acrex_relay_set_maxRelays, _result, _used]] call autotest_fnc_log;
            if (_used isEqualType []) then {
                ["no relay twice, and not more than the limit", [count (_used arrayIntersect _used), count _used <= round acrex_relay_set_maxRelays], [count _used, true]] call autotest_fnc_checkEqual;
            };
            [_result, _used]
        };

        // forgets every value, so everything has to be asked again; with true also the map of the relays
        autotest_fnc_forget = {
            params [["_map", false]];
            [{ (values acrex_relay_legs) findIf { _x select 2 } == -1 }, 10] call autotest_fnc_waitFor;
            isNil {
                { _x call { { _this deleteAt _x } forEach (keys _this) } } forEach [acrex_relay_legs, acrex_relay_directQuality, acrex_relay_relayInUse, acrex_relay_noContact, acrex_relay_chains];
                acrex_relay_rejected = ["", -1e6, 0, -1e6, [0, 0, 0], [0, 0, 0]];
                // another setting than any real one: the map starts again
                if (_map) then { acrex_relay_linkSettings = [] };
            };
        };

        // dBm from one antenna to another [position, direction, class] with the current model, -992 without an answer
        autotest_fnc_leg = {
            params ["_from", "_to", "_mW"];
            private _id = format ["autotest_leg_%1", diag_frameNo];
            private _args = [_id] + _from + _to + [autotest_frequency, _mW, acre_sys_signal_signalModel];
            private _start = diag_tickTime;
            private _dBm = -992;
            while { _dBm == -992 && { diag_tickTime - _start < 10 } } do {
                isNil { _dBm = _args call acrex_relay_fnc_calcLeg };
                uiSleep 0.1;
            };
            _dBm
        };

        private _masts = [];
        private _ids = [];
        {
            private _mast = createVehicle ["Land_TTowerSmall_1_F", _x, [], 0, "CAN_COLLIDE"];
            _masts pushBack _mast;
            (_ctx get "objects") pushBack _mast;
            [_mast, [["height", 6], ["power", RELAY_POWER], ["name", format ["Mast %1", _forEachIndex]]]] call acrex_relay_fnc_addRelay;
            _ids pushBack ((((call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _mast }) param [0, createHashMap]) getOrDefault ["id", -1]);
        } forEach [[2000, 3000, 0], [4000, 3000, 0], [6000, 3000, 0], [4000, 4500, 0]];
        _ctx set ["masts", _masts];
        _ctx set ["ids", _ids];
        ["four relays", -1 in _ids, false] call autotest_fnc_checkEqual;
        _ctx set ["ready", true];
    }, 120],

    ["Two and three relays in a row, hop limit, best way, a relay switched off and destroyed", {
        params ["_ctx"];
        if !("ready" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_rx"];
        (_ctx get "masts") params ["_m0", "_m1", "_m2", "_m3"];
        (_ctx get "ids") params ["_r0", "_r1", "_r2", "_r3"];
        private _args = [autotest_frequency, RELAY_POWER, _rx, _tx];

        {
            _x params ["_model", "_name"];
            [format ["signal model %1 (%2)", _model, _name]] call autotest_fnc_log;
            acre_sys_signal_signalModel = _model;
            { [_x, true] call acrex_relay_fnc_setRelayActive } forEach [_m0, _m1, _m2];
            [_m3, false] call acrex_relay_fnc_setRelayActive;
            [8] call autotest_fnc_setMax;
            [true] call autotest_fnc_forget;

            private _three = [_tx, _rx] call autotest_fnc_measure;
            [_name + ": three relays in a row", _three select 1, [_r0, _r1, _r2]] call autotest_fnc_checkEqual;
            private _links = [[_r0, _r1], [_r1, _r2], [_r0, _r2]] apply { [_x select 0, _x select 1, autotest_frequency] call acrex_relay_fnc_getLink };
            [format ["%1: links r0>r1, r1>r2, r0>r2 %2 dBm", _name, _links]] call autotest_fnc_log;
            private _weakest = [(_links select 0) min (_links select 1), _rx] call acrex_relay_fnc_dbmToPx;
            [_name + ": quality of the weakest leg", abs ((_three select 0 select 0) - _weakest) < 0.02, [_three select 0, _weakest]] call autotest_fnc_check;

            private _back = [_rx, _tx] call autotest_fnc_measure;
            [_name + ": the other direction", _back select 1, [_r2, _r1, _r0]] call autotest_fnc_checkEqual;

            // the limit
            [3] call autotest_fnc_setMax;
            [_name + ": limit 3, the same way", ([_tx, _rx] call autotest_fnc_measure) select 1, [_r0, _r1, _r2]] call autotest_fnc_checkEqual;
            [2] call autotest_fnc_setMax;
            private _two = [_tx, _rx] call autotest_fnc_measure;
            [_name + ": limit 2, weaker but there", [(_two select 0 select 0) > 0, (_two select 0 select 0) < (_three select 0 select 0)], [true, true]] call autotest_fnc_checkEqual;
            [1] call autotest_fnc_setMax;
            private _one = [_tx, _rx] call autotest_fnc_measure;
            [_name + ": limit 1, one relay", (_one select 1) in [_r0, _r1, _r2], _one] call autotest_fnc_check;
            [_name + ": limit 1, no map", [count acrex_relay_links, count acrex_relay_linkFrequencies, acrex_relay_linkQueue], [0, 0, []]] call autotest_fnc_checkEqual;
            [_name + ": limit 1, no connections", [_m0] call acrex_relay_fnc_getConnections, [[], false]] call autotest_fnc_checkEqual;

            // a better direct signal
            [8] call autotest_fnc_setMax;
            autotest_direct = [0.9, -60];
            // while relays carry the contact, a direct signal that was too weak is asked for every 10 s only, as with one relay
            private _direct = [{ (_this call autotest_fnc_ask) isEqualTo [0.9, -60] }, 13, _args] call autotest_fnc_waitFor;
            [_name + ": direct signal better than the chain, used within 13 s", [_direct, acrex_relay_lastRelayUse get (_tx + ">" + _rx)], [true, ""]] call autotest_fnc_checkEqual;
            autotest_direct = [0, -150];

            // the middle one switched off while the chain is in use: the call goes on, and nothing is calculated for it
            [_tx, _rx] call autotest_fnc_measure;
            private _requests = acrex_relay_linkRequests;
            [_m1, false] call acrex_relay_fnc_setRelayActive;
            private _now = _args call autotest_fnc_ask;
            [_name + ": switched off in the chain, no gap", (_now select 0) > 0, _now] call autotest_fnc_check;
            private _off = [_tx, _rx] call autotest_fnc_measure;
            [_name + ": two relays in a row", _off select 1, [_r0, _r2]] call autotest_fnc_checkEqual;
            [_m1, true] call acrex_relay_fnc_setRelayActive;
            [_name + ": switched on again", ([_tx, _rx] call autotest_fnc_measure) select 1, [_r0, _r1, _r2]] call autotest_fnc_checkEqual;
            [_name + ": off and on again without a request for the map", acrex_relay_linkRequests - _requests, 0] call autotest_fnc_checkEqual;

            // a detour: worse than the way over r1, better than without one
            [_m3, true] call acrex_relay_fnc_setRelayActive;
            [_name + ": the best of several ways", ([_tx, _rx] call autotest_fnc_measure) select 1, [_r0, _r1, _r2]] call autotest_fnc_checkEqual;
            [_m1, false] call acrex_relay_fnc_setRelayActive;
            [_name + ": the next best one without r1", ([_tx, _rx] call autotest_fnc_measure) select 1, [_r0, _r3, _r2]] call autotest_fnc_checkEqual;
        } forEach [[1, "LOS Simple"], [2, "LOS Multipath"]];

        // destroyed while in use
        _m3 setDamage [1, false];
        private _now = _args call autotest_fnc_ask;
        ["destroyed in the chain, no gap", (_now select 0) > 0, _now] call autotest_fnc_check;
        ["destroyed in the chain, the way without it", ([_tx, _rx] call autotest_fnc_measure) select 1, [_r0, _r2]] call autotest_fnc_checkEqual;
        [_m1, true] call acrex_relay_fnc_setRelayActive;
    }, 400],

    ["Loss per relay: the search on given values, also against every possible way", {
        private _fnc_known = { _this apply { [_x, true] } };
        // [text, from the transmitter, to the receiver, links [from, to, quality], most relays, loss, wanted way, quality, strongest]
        {
            _x params ["_title", "_in", "_out", "_pairs", "_max", "_loss", "_way", "_quality", "_strongest"];
            private _links = _in apply { [] };
            { _x params ["_from", "_to", "_link"]; (_links select _from) pushBack [_to, _link, true] } forEach _pairs;
            private _found = [_in call _fnc_known, _out call _fnc_known, _links, _max, false, _loss] call acrex_relay_fnc_findBestWay;
            _found params ["_foundQuality", "_foundWay", "", "_foundStrongest"];
            [_title, _foundWay isEqualTo _way && { abs (_foundQuality - _quality) < 0.0001 } && { abs (_foundStrongest - _strongest) < 0.0001 }, [_found, "wanted", _quality, _way, _strongest]] call autotest_fnc_check;
        } forEach [
            ["a shorter way to a relay that looks worse there, but ends better", [0.8, 1, 0], [0, 0, 1], [[1, 0, 1], [0, 2, 0.8]], 3, 0.15, [0, 2], 0.578, 0.8],
            ["without the loss the strongest way wins, over three relays", [0.8, 0.9, 0, 0], [0.8, 0, 0, 0.9], [[1, 2, 0.9], [2, 3, 0.9]], 3, 0, [1, 2, 3], 0.9, 0.9],
            ["with 15 % the single relay wins there", [0.8, 0.9, 0, 0], [0.8, 0, 0, 0.9], [[1, 2, 0.9], [2, 3, 0.9]], 3, 0.15, [0], 0.68, 0.9],
            ["three relays still win when they are much stronger", [0.5, 1, 0, 0], [0.5, 0, 0, 1], [[1, 2, 1], [2, 3, 1]], 3, 0.15, [1, 2, 3], 0.614125, 1],
            ["equal quality without a loss: the shorter way", [0.8, 0.8], [0.8, 0], [[1, 0, 0.8]], 3, 0, [0], 0.8, 0.8],
            ["equal quality with a loss: the shorter way", [0.4, 0.8, 0], [0.4, 0, 0.8], [[1, 2, 0.8]], 3, 0.5, [0], 0.2, 0.8],
            ["not more relays than allowed", [0.1, 1, 0, 0], [0.1, 0, 0, 1], [[1, 2, 1], [2, 3, 1]], 2, 0.15, [0], 0.085, 0.1],
            ["no contact", [0, 0], [1, 1], [[0, 1, 1]], 3, 0.15, [], 0, 0]
        ];
        ["one, two and three relays", [1, 2, 3] apply { ([1, _x, 0.15] call acrex_relay_fnc_applyLoss) toFixed 4 }, ["0.8500", "0.7225", "0.6141"]] call autotest_fnc_checkEqual;

        // random values for five relays, up to three on a way: the same as trying all 85 ways
        private _wrong = [];
        for "_run" from 1 to 60 do {
            private _fnc_random = { [0, (floor random 21) / 20] select (random 1 < 0.7) };
            private _in = [0, 1, 2, 3, 4] apply { call _fnc_random };
            private _out = [0, 1, 2, 3, 4] apply { call _fnc_random };
            private _matrix = [0, 1, 2, 3, 4] apply { [0, 1, 2, 3, 4] apply { call _fnc_random } };
            private _links = _matrix apply { private _row = []; { if (_x > 0) then { _row pushBack [_forEachIndex, _x, true] } } forEach _x; _row };
            { private _from = _forEachIndex; _links set [_from, _x select { (_x select 0) != _from }] } forEach _links;
            private _loss = [0, 0.15, 0.5] select (_run mod 3);

            private _ways = [];
            for "_a" from 0 to 4 do {
                _ways pushBack [_a];
                for "_b" from 0 to 4 do {
                    if (_b == _a) then { continue };
                    _ways pushBack [_a, _b];
                    for "_c" from 0 to 4 do { if !(_c in [_a, _b]) then { _ways pushBack [_a, _b, _c] } };
                };
            };
            private _best = 0;
            private _strongest = 0;
            {
                private _way = _x;
                private _weakest = (_in select (_way select 0)) min (_out select (_way select -1));
                for "_i" from 1 to (count _way - 1) do { _weakest = _weakest min ((_matrix select (_way select (_i - 1))) select (_way select _i)) };
                _strongest = _strongest max _weakest;
                _best = _best max ([_weakest, count _way, _loss] call acrex_relay_fnc_applyLoss);
            } forEach _ways;
            private _found = [_in call _fnc_known, _out call _fnc_known, _links, 3, false, _loss] call acrex_relay_fnc_findBestWay;
            if (abs ((_found select 0) - _best) > 0.0001 || { abs ((_found select 3) - _strongest) > 0.0001 }) then { _wrong pushBack [_in, _out, _matrix, _loss, _found, _best, _strongest] };
        };
        ["60 random sets: the best quality and the strongest way of all 85", [count _wrong, _wrong param [0, []]], [0, []]] call autotest_fnc_checkEqual;
    }, 60],

    ["Loss per relay: a transmission over relays sounds worse and is as strong as before", {
        params ["_ctx"];
        if !("ready" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_rx"];
        (_ctx get "masts") params ["_m0", "_m1", "_m2", "_m3"];
        acre_sys_signal_signalModel = 1;
        [8] call autotest_fnc_setMax;
        { [_x, true] call acrex_relay_fnc_setRelayActive } forEach [_m0, _m1, _m2];
        [_m3, false] call acrex_relay_fnc_setRelayActive;
        {
            _x params ["_title", "_relays"];
            { [_x, _x in _relays] call acrex_relay_fnc_setRelayActive } forEach [_m0, _m1, _m2];
            [0] call autotest_fnc_setLoss;
            [true] call autotest_fnc_forget;
            ([_tx, _rx] call autotest_fnc_measure) params ["_without", "_wayWithout"];
            [15] call autotest_fnc_setLoss;
            [true] call autotest_fnc_forget;
            ([_tx, _rx] call autotest_fnc_measure) params ["_with", "_wayWith"];
            [0] call autotest_fnc_setLoss;
            private _fnc_count = { if (_this isEqualType []) then { count _this } else { [1, 0] select (_this isEqualTo "") } };
            private _count = _wayWithout call _fnc_count;
            [_title + ": there is contact over a relay", (_without select 0) > 0 && { _count > 0 }, [_without, _wayWithout]] call autotest_fnc_check;
            private _least = [_without select 0, _count, 0.15] call acrex_relay_fnc_applyLoss;
            [_title + ": the quality with the loss", if (_wayWith isEqualTo _wayWithout) then { abs ((_with select 0) - _least) < 0.01 } else { (_with select 0) >= _least - 0.01 }, [_without, _wayWithout, _with, _wayWith, _least]] call autotest_fnc_check;
            [_title + ": worse than without", (_with select 0) < (_without select 0), [_without select 0, _with select 0]] call autotest_fnc_check;
            // the squelch of a radio looks at these: the loss must not cut a transmission off
            [_title + ": the same dBm", abs ((_with select 1) - (_without select 1)) < 0.5, [_without select 1, _with select 1]] call autotest_fnc_check;
        } forEach [["one relay", [_m1]], ["three relays", [_m0, _m1, _m2]]];

        // a direct signal as good as a relay can be: no relay is asked
        private _args = [autotest_frequency, RELAY_POWER, _rx, _tx];
        [15] call autotest_fnc_setLoss;
        {
            _x params ["_quality", "_direct"];
            autotest_direct = [_quality, -60];
            [true] call autotest_fnc_forget;
            // the radios are far apart: the direct signal comes first once it has been heard
            for "_i" from 1 to 2 do { _args call autotest_fnc_ask; uiSleep 0.2 };
            [{ (values acrex_relay_legs) findIf { _x select 2 } == -1 }, 10] call autotest_fnc_waitFor;
            isNil { { acrex_relay_legs deleteAt _x } forEach (keys acrex_relay_legs) };
            for "_i" from 1 to 5 do { _args call autotest_fnc_ask; uiSleep 0.2 };
            private _asked = (keys acrex_relay_legs) findIf { _tx in _x && { !("estimate" in _x) } } != -1;
            [format ["direct signal of %1: relays asked", _quality], _asked, !_direct] call autotest_fnc_checkEqual;
        } forEach [[0.86, true], [0.5, false]];
        autotest_direct = [0, -150];
        [0] call autotest_fnc_setLoss;
        { [_x, true] call acrex_relay_fnc_setRelayActive } forEach [_m0, _m1, _m2];
        [true] call autotest_fnc_forget;
    }, 200],

    ["Only the links of a changed relay are calculated again, moved relay", {
        params ["_ctx"];
        if !("ready" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_rx"];
        (_ctx get "masts") params ["_m0", "_m1", "_m2"];
        (_ctx get "ids") params ["_r0", "_r1", "_r2"];
        acre_sys_signal_signalModel = 1;
        [8] call autotest_fnc_setMax;
        [_tx, _rx] call autotest_fnc_measure;
        private _frequencies = count acrex_relay_linkFrequencies;
        private _fnc_requests = {
            params ["_code"];
            private _before = acrex_relay_linkRequests;
            call _code;
            call autotest_fnc_settle;
            (acrex_relay_linkRequests - _before) / _frequencies
        };

        ["nothing changed, no request", [{ uiSleep 2 }] call _fnc_requests, 0] call autotest_fnc_checkEqual;
        private _untouched = acrex_relay_links get [_r0, _r2, autotest_frequency];
        ["moved 1 m, no request", [{ _m1 setPosATL [4001, 3000, 0] }] call _fnc_requests, 0] call autotest_fnc_checkEqual;
        ["moved 100 m, the four links from and to it", [{ _m1 setPosATL [4100, 3000, 0] }] call _fnc_requests, 4] call autotest_fnc_checkEqual;
        ["the link between the others stays", acrex_relay_links get [_r0, _r2, autotest_frequency], _untouched] call autotest_fnc_checkEqual;

        // carried: nothing is calculated until it's at rest
        private _carried = [{
            for "_i" from 1 to 12 do { _m1 setPosATL [4100, 3000 + 10 * _i, 0]; uiSleep 0.4 };
            acrex_relay_linkRequests - _before
        }] call {
            params ["_code"];
            private _before = acrex_relay_linkRequests;
            [call _code, _before]
        };
        ["carried for 5 s, no request meanwhile", _carried select 0, 0] call autotest_fnc_checkEqual;
        call autotest_fnc_settle;
        ["at rest again, the four links", (acrex_relay_linkRequests - (_carried select 1)) / _frequencies, 4] call autotest_fnc_checkEqual;

        // out of the way: the chain does without it
        ["moved 4 km, four links", [{ _m1 setPosATL [4000, 7500, 0] }] call _fnc_requests, 4] call autotest_fnc_checkEqual;
        ["moved away, not in the chain any more", ([_tx, _rx] call autotest_fnc_measure) select 1, [_r0, _r2]] call autotest_fnc_checkEqual;
        ["moved back, four links", [{ _m1 setPosATL [4000, 3000, 0] }] call _fnc_requests, 4] call autotest_fnc_checkEqual;
        ["moved back, in the chain again", ([_tx, _rx] call autotest_fnc_measure) select 1, [_r0, _r1, _r2]] call autotest_fnc_checkEqual;

        // the power only counts for what a relay sends. addRelay again gives the relay a new ID, updateRelay doesn't
        private _relay = ((call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _m1 }) select 0;
        ["other power, the two links from it", [{ _relay set ["power", RELAY_POWER * 2] }] call _fnc_requests, 2] call autotest_fnc_checkEqual;
        ["power back, the two links from it", [{ _relay set ["power", RELAY_POWER] }] call _fnc_requests, 2] call autotest_fnc_checkEqual;

        // a new relay: only its links
        private _mast = createVehicle ["Land_TTowerSmall_1_F", [5000, 2000, 0], [], 0, "CAN_COLLIDE"];
        (_ctx get "objects") pushBack _mast;
        ["new relay, the six links from and to it", [{ [_mast, [["height", 6], ["power", RELAY_POWER]]] call acrex_relay_fnc_addRelay }] call _fnc_requests, 6] call autotest_fnc_checkEqual;
        private _id = (((call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _mast }) select 0) get "id";
        ["removed relay, no request", [{ [_mast] call acrex_relay_fnc_removeRelay }] call _fnc_requests, 0] call autotest_fnc_checkEqual;
        ["removed relay, its links are gone", (keys acrex_relay_links) select { _id in (_x select [0, 2]) }, []] call autotest_fnc_checkEqual;
    }, 200],

    ["A rack with two kinds of radios: links for each kind, only what has changed is calculated again", {
        params ["_ctx"];
        if !("ready" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        acre_sys_signal_signalModel = 1;
        [8] call autotest_fnc_setMax;
        // one frequency for both radios, the AN/PRC-77 in the first slot takes it, and one only the AN/PRC-117F has
        private _low = 60;
        private _high = 100;
        { [_x] call acrex_relay_fnc_requestLinks } forEach [_low, _high];
        call autotest_fnc_settle;

        private _box = createVehicle ["Box_NATO_Equip_F", [4500, 3500, 0], [], 0, "CAN_COLLIDE"];
        _box allowDamage false;
        (_ctx get "objects") pushBack _box;
        [_box, [["slots", 2], ["modes", ["relay", "relay"]]]] call acrex_racks_fnc_initRack;
        [_box, 0, "ACRE_PRC77"] call acrex_racks_fnc_createRadio;
        [_box, 1, "ACRE_PRC117F"] call acrex_racks_fnc_createRadio;
        private _there = [{ !("" in ([_this] call acrex_racks_fnc_getRadios)) }, 60, _box] call autotest_fnc_waitFor;
        ["both radios in the rack within 60 s", _there] call autotest_fnc_check;
        if (!_there) exitWith {};
        // in Relay Mode from the start: a relay by itself
        private _relay = ((call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _box }) param [0, createHashMap];
        private _id = _relay get "id";
        ([_box] call acrex_racks_fnc_getRadios) params ["_r77", "_r117"];
        [{ count ([_this] call acrex_relay_fnc_getRelayRadios) == 2 }, 5, _relay] call autotest_fnc_waitFor;
        call autotest_fnc_settle;
        private _fnc_radio = { private _radio = [_relay, _this, "", ""] call acrex_relay_fnc_getForwardRadio; if (isNil "_radio") then { "none" } else { _radio } };
        ["each frequency over its radio", [_low, _high] apply { _x call _fnc_radio }, [_r77, _r117]] call autotest_fnc_checkEqual;
        private _fnc_places = { ["ACRE_PRC77", "ACRE_PRC117F"] apply { (acrex_relay_linkPlaces getOrDefault [[_id, _x], ["", "", ""]]) select 2 } };
        ["a place for each kind, with its own antenna", call _fnc_places, ["ACRE_AT271_38", "ACRE_123CM_VHF_TNC"]] call autotest_fnc_checkEqual;

        // requests on these frequencies, from and to every other relay
        private _frequencies = keys acrex_relay_linkFrequencies;
        private _others = { !isNil { [_x, _low, "", ""] call acrex_relay_fnc_getForwardRadio } } count ((call acrex_relay_fnc_getRelays) select { (_x get "id") != _id });
        private _shared = { _x >= 30 && { _x <= 76 } } count _frequencies;
        private _all = { _x >= 30 && { _x <= 512 } } count _frequencies;
        private _fnc_requests = {
            private _before = acrex_relay_linkRequests;
            call _this;
            uiSleep 1.2;
            call autotest_fnc_settle;
            acrex_relay_linkRequests - _before
        };
        ["nothing changed, no request", { uiSleep 1 } call _fnc_requests, 0] call autotest_fnc_checkEqual;
        private _highLink = +(acrex_relay_links get [_id, (_ctx get "ids") select 0, _high]);
        ["AN/PRC-77 in Radio Operator Mode: only the frequencies it had, now over the AN/PRC-117F", { [_box, 0, "operator"] call acrex_racks_fnc_setMode } call _fnc_requests, 2 * _others * _shared] call autotest_fnc_checkEqual;
        ["the other frequency keeps its link", acrex_relay_links get [_id, (_ctx get "ids") select 0, _high], _highLink] call autotest_fnc_checkEqual;
        ["no radio left in Relay Mode: no request", { [_box, 1, "operator"] call acrex_racks_fnc_setMode } call _fnc_requests, 0] call autotest_fnc_checkEqual;
        ["back as it was: the old links count, no request", { [_box, 1, "relay"] call acrex_racks_fnc_setMode } call _fnc_requests, 0] call autotest_fnc_checkEqual;
        ["moved 100 m: all its links", { _box setPosATL [4600, 3500, 0] } call _fnc_requests, 2 * _others * _all] call autotest_fnc_checkEqual;

        // a ground spike
        private _spike = createVehicle ["vhf30108Item", [4604, 3500, 0], [], 0, "CAN_COLLIDE"];
        (_ctx get "objects") pushBack _spike;
        private _requests = { [_box, _spike] call acrex_racks_fnc_connectServer } call _fnc_requests;
        ["ground spike connected: all its links", [_requests, (call _fnc_places) select 1], [2 * _others * _all, "ACRE_643CM_VHF_TNC"]] call autotest_fnc_checkEqual;
        _requests = { [_box] call acrex_racks_fnc_disconnectServer } call _fnc_requests;
        ["disconnected: all its links, over its own antenna again", [_requests, (call _fnc_places) select 1], [2 * _others * _all, "ACRE_123CM_VHF_TNC"]] call autotest_fnc_checkEqual;

        [_box] call acrex_relay_fnc_removeRelay;
        uiSleep 2.5;
        ["removed: no links and no places left", [(keys acrex_relay_links) select { _id in (_x select [0, 2]) }, (keys acrex_relay_linkPlaces) select { (_x select 0) == _id }], [[], []]] call autotest_fnc_checkEqual;
        { deleteVehicle _x } forEach [_box, _spike];
        { acrex_relay_linkFrequencies deleteAt _x } forEach ([_low, _high] - [autotest_frequency]);
    }, 200],

    ["Checks at a rack: hardware, the relays it reaches directly and over others, who may use them", {
        params ["_ctx"];
        if !("ready" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "ids") params ["_r0", "_r1", "_r2"];
        acre_sys_signal_signalModel = 1;
        [3] call autotest_fnc_setMax;
        [0] call autotest_fnc_setLoss;

        // who
        private _fnc_who = { params ["_value"]; ["acrex_relay_set_checkNetwork", _value, 0, "server"] call CBA_settings_fnc_set; [{ acrex_relay_set_checkNetwork == _this }, 5, _value] call autotest_fnc_waitFor; [player, "network"] call acrex_relay_fnc_canCheck };
        private _hacker = player getUnitTrait "UAVHacker";
        player setUnitTrait ["UAVHacker", false];
        private _without = [0, 1, 2] apply { [_x] call _fnc_who };
        player setUnitTrait ["UAVHacker", true];
        private _with = [0, 1, 2] apply { [_x] call _fnc_who };
        ["everyone, only UAV hackers, nobody: without and with the trait", [_without, _with], [[true, false, false], [true, true, false]]] call autotest_fnc_checkEqual;
        ["the hardware has its own setting", [player, "hardware"] call acrex_relay_fnc_canCheck] call autotest_fnc_check;
        player setUnitTrait ["UAVHacker", _hacker];
        [0] call _fnc_who;

        private _box = createVehicle ["Box_NATO_Equip_F", [1600, 3000, 0], [], 0, "CAN_COLLIDE"];
        _box allowDamage false;
        (_ctx get "objects") pushBack _box;
        [_box, [["slots", 2]]] call acrex_racks_fnc_initRack;
        private _fnc_fine = { ([_box] call acrex_relay_fnc_getHardwareFindings) apply { _x select 0 } };
        // per slot: its number, then no radio
        ["hardware, empty: a radio is missing in both slots", call _fnc_fine, [true, false, true, false]] call autotest_fnc_checkEqual;
        [_box, 0, "ACRE_PRC152", [_ctx get "radios" select 0] call acre_api_fnc_getRadioChannel] call acrex_racks_fnc_createRadio;
        private _there = [{ "_id_" in (([_this] call acrex_racks_fnc_getRadios) select 0) }, 60, _box] call autotest_fnc_waitFor;
        ["radio in the rack within 60 s", _there] call autotest_fnc_check;
        if (!_there) exitWith {};
        uiSleep 1;
        private _radio = ([_box] call acrex_racks_fnc_getRadios) select 0;
        private _findings = [_box] call acrex_relay_fnc_getHardwareFindings;
        [format ["hardware: %1", _findings]] call autotest_fnc_log;
        ["hardware: number, radio, on, mode and antenna of slot 1, then slot 2", _findings apply { _x select 0 }, [true, true, true, true, true, true, false]] call autotest_fnc_checkEqual;
        ["hardware: mode and the internal antenna as a hint", [(_findings select 3) select 1, (_findings select 4) select 1 isEqualTo format [localize "STR_acrex_relay_finding_internalAntenna", getText (configFile >> "CfgAcreComponents" >> "ACRE_100CM_VHF_TNC" >> "shortName"), 1]], [localize "STR_acrex_relay_finding_modeOperator", true]] call autotest_fnc_checkEqual;
        [_radio, "setOnOffState", 0] call acre_sys_data_fnc_dataEvent;
        ["hardware: switched off is a fault", ((([_box] call acrex_relay_fnc_getHardwareFindings) select 2) select 0), false] call autotest_fnc_checkEqual;
        ["network: no radio that is on", ([[_box] call acrex_relay_fnc_startNetworkCheck, false] call acrex_relay_fnc_getNetworkFindings) apply { [_x select 0, _x select 2] }, [[false, -1]]] call autotest_fnc_checkEqual;
        [_radio, "setOnOffState", 1] call acre_sys_data_fnc_dataEvent;

        // direct: the radio sends with watts and reaches all, the relays send with RELAY_POWER
        private _fnc_run = {
            params ["_check"];
            private _open = 0;
            private _start = diag_tickTime;
            waitUntil {
                private _done = false;
                isNil { _done = [_check] call acrex_relay_fnc_runNetworkCheck };
                _open = _open max ({ (_x select 5) && { (_x select 6) == -992 } } count (_check get "legs"));
                uiSleep 0.05;
                _done || { diag_tickTime - _start > 25 }
            };
            [_open, diag_tickTime - _start]
        };
        {
            _x params ["_model", "_name"];
            acre_sys_signal_signalModel = _model;
            private _check = [_box] call acrex_relay_fnc_startNetworkCheck;
            (_check call { [_this] call _fnc_run }) params ["_open", "_seconds"];
            private _direct = [_check, false] call acrex_relay_fnc_getNetworkFindings;
            [format ["%1, direct in %2 s, at most %3 open: %4", _name, _seconds toFixed 2, _open, _direct]] call autotest_fnc_log;
            [_name + ": three relays, both directions, all answered", [count (_check get "legs"), { (_x select 6) == -992 } count (_check get "legs")], [6, 0]] call autotest_fnc_checkEqual;
            [_name + ": at most four requests at a time", _open <= 4, _open] call autotest_fnc_check;
            private _first = _direct select 0;
            [_name + ": the nearest first, by name, both ways", [_first select 0, _first select 2, "Mast 0" in (_first select 1)], [true, _r0, true]] call autotest_fnc_checkEqual;
            private _places = _direct select { (str mapGridPosition [2000, 3000, 0]) in (_x select 1) };
            [_name + ": no place in the list", _places, []] call autotest_fnc_checkEqual;
            [_name + ": the quality is that of both legs", _direct apply {
                private _id = _x select 2;
                private _fnc_px = { private _way = _this; private _legs = _check get "legs"; [(_legs select (_legs findIf { (_x select 1) == _id && { (_x select 2) isEqualTo _way } })) select 6, _radio] call acrex_relay_fnc_dbmToPx };
                private _wanted = ["out" call _fnc_px, "in" call _fnc_px];
                (_x select 3) isEqualTo _wanted && { (_x select 0) isEqualTo (selectMin _wanted > 0) }
            }, _direct apply { true }] call autotest_fnc_checkEqual;
        } forEach [[2, "LOS Multipath"], [1, "LOS Simple"]];

        // chained, with given answers: only the first mast is reached, the links between them are those of the map
        private _check = [_box] call acrex_relay_fnc_startNetworkCheck;
        call autotest_fnc_settle;
        private _fnc_give = {
            params ["_id", "_out", "_in"];
            { if ((_x select 1) == _id) then { _x set [6, [_in, _out] select ((_x select 2) isEqualTo "out")] } } forEach (_check get "legs");
        };
        { _x call _fnc_give } forEach [[_r0, -60, -150], [_r1, -150, -150], [_r2, -150, -150]];
        _check set ["done", true];
        private _oneWay = [_check, false] call acrex_relay_fnc_getNetworkFindings;
        ["one way: only the first one, and that is pointed out", _oneWay apply { [_x select 0, _x select 2, (_x select 3) select 1] }, [[false, _r0, 0]]] call autotest_fnc_checkEqual;
        ["one way: the words", [localize "STR_acrex_relay_network_youNone", localize "STR_acrex_relay_network_itGood"] apply { _x in (_oneWay select 0 select 1) }, [true, true]] call autotest_fnc_checkEqual;
        private _chained = [_check, true] call acrex_relay_fnc_getNetworkFindings;
        [format ["chained: %1", _chained]] call autotest_fnc_log;
        private _ways = _chained apply { [_x select 2, (_x select 3) select 1] };
        _ways sort true;
        ["chained: the other two, over the ones before", _ways, [[_r1, [_r0, _r1]], [_r2, [_r0, _r1, _r2]]]] call autotest_fnc_checkEqual;
        private _far = _chained select (_chained findIf { (_x select 2) == _r2 });
        ["chained: the way by name, in order", ["Mast 2", "Mast 0, Mast 1"] apply { _x in (_far select 1) }, [true, true]] call autotest_fnc_checkEqual;
        private _quality = (_far select 3) select 0;
        [15] call autotest_fnc_setLoss;
        private _lossy = [_check, true] call acrex_relay_fnc_getNetworkFindings;
        private _farLossy = _lossy select (_lossy findIf { (_x select 2) == _r2 });
        ["chained: the loss of the relays in between counts", abs (((_farLossy select 3) select 0) - ([_quality, count ((_farLossy select 3) select 1) - 1, 0.15] call acrex_relay_fnc_applyLoss)) < 0.02, [_quality, _farLossy]] call autotest_fnc_check;
        [0] call autotest_fnc_setLoss;
        [1] call autotest_fnc_setMax;
        ["chained: no relay chains in the mission is said so", [_check, true] call acrex_relay_fnc_getNetworkFindings, [[false, localize "STR_acrex_relay_network_noChains", -1, []]]] call autotest_fnc_checkEqual;
        [3] call autotest_fnc_setMax;

        // a transmission goes first
        _check = [_box] call acrex_relay_fnc_startNetworkCheck;
        acrex_relay_lastSignalRequest = diag_tickTime + 5;
        isNil { [_check] call acrex_relay_fnc_runNetworkCheck };
        ["while somebody transmits: one request at a time", { _x select 5 } count (_check get "legs"), 1] call autotest_fnc_checkEqual;
        private _blocked = [_box] call acrex_relay_fnc_startNetworkCheck;
        acrex_relay_legs set ["acrex_relay_autotest", [-992, diag_tickTime, true, -1, [], [], 0]];
        isNil { [_blocked] call acrex_relay_fnc_runNetworkCheck };
        ["while a transmission waits for an answer: none", { _x select 5 } count (_blocked get "legs"), 0] call autotest_fnc_checkEqual;
        acrex_relay_legs deleteAt "acrex_relay_autotest";
        acrex_relay_lastSignalRequest = -1e6;

        // as a player does it, with the progress bar. In the run of 2026-12-17 it reported nothing: three ways, and what ACE looks at
        // whenever that changes. ACE's reason is in the RPT ("check ended by ACE")
        private _handler = ["acrex_relay_stationChecked", { autotest_stationChecked = _this }] call CBA_fnc_addEventHandler;
        {
            _x params ["_title", "_kind", "_unscheduled", "_wanted"];
            autotest_stationChecked = [];
            private _start = diag_tickTime;
            if (_unscheduled) then { isNil { [_box, _kind] call acrex_relay_fnc_checkStation } } else { [_box, _kind] call acrex_relay_fnc_checkStation };
            private _seen = [];
            waitUntil {
                private _now = [];
                isNil {
                    _now = [
                        ["dialog", dialog], ["bar", !isNull (uiNamespace getVariable ["ace_common_ctrlProgressBar", controlNull])],
                        ["player", ACE_player isEqualTo player && { acre_player isEqualTo player }], ["box", alive _box],
                        ["against it", (keys ace_common_interactionConditions) select { !([ACE_player, objNull] call (ace_common_interactionConditions get _x)) }]
                    ];
                };
                if (_now isNotEqualTo _seen) then { _seen = _now; [format ["%1: after %2 s %3", _title, (diag_tickTime - _start) toFixed 2, _now]] call autotest_fnc_log };
                autotest_stationChecked isNotEqualTo [] || { diag_tickTime - _start > 25 }
            };
            private _seconds = diag_tickTime - _start;
            [_title + ": done after at least 3 s, long before 20 s", autotest_stationChecked isNotEqualTo [] && { _seconds >= 2.9 } && { _seconds < 15 }, _seconds] call autotest_fnc_check;
            [_title + ": as many findings as expected", count (autotest_stationChecked param [2, []]), _wanted] call autotest_fnc_checkEqual;
            closeDialog 0;
            uiSleep 0.5;
        } forEach [
            ["hardware, as the menu calls it", "hardware", true, count ([_box] call acrex_relay_fnc_getHardwareFindings)],
            ["direct, as the menu calls it", "direct", true, 3],
            ["direct, from a script", "direct", false, 3]
        ];
        ["acrex_relay_stationChecked", _handler] call CBA_fnc_removeEventHandler;
        hintSilent "";

        // the same for the radio the player has in use
        private _place = getPosASL player;
        player setPosASL AGLToASL [1590, 3000, 0];
        private _old = [] call acre_api_fnc_getCurrentRadioList;
        private _current = [] call acre_api_fnc_getCurrentRadio;
        player addItemToBackpack "ACRE_PRC152";
        private _fnc_own = { (([] call acre_api_fnc_getCurrentRadioList) - _old) param [0, ""] };
        [{ ([] call _this) isNotEqualTo "" }, 30, _fnc_own] call autotest_fnc_waitFor;
        private _own = call _fnc_own;
        ["radio check: the player has a PRC-152", _own isNotEqualTo ""] call autotest_fnc_check;
        // ACRE2 makes the first radio the current one, whenever it notices a new one (sys_radio fnc_monitorRadiosPFH): that can come later
        private _inUse = [{
            private _is = (toLower ([] call acre_api_fnc_getCurrentRadio)) isEqualTo toLower _this;
            if (!_is) then { [_this] call acre_api_fnc_setCurrentRadio };
            _is
        }, 15, _own] call autotest_fnc_waitFor;
        ["radio check: the new PRC-152 is in use within 15 s", _inUse, [] call acre_api_fnc_getCurrentRadio] call autotest_fnc_check;
        _check = [player] call acrex_relay_fnc_startNetworkCheck;
        ["radio check: for this radio only", (_check get "radios") apply { toLower (_x select 0) }, [toLower _own]] call autotest_fnc_checkEqual;
        [_check] call _fnc_run;
        private _direct = [_check, false] call acrex_relay_fnc_getNetworkFindings;
        [format ["radio check: %1", _direct]] call autotest_fnc_log;
        ["radio check: which radio, then the three relays", ["PRC-152" in (_direct select 0 select 1), _direct select 0 select 2, (_direct apply { _x select 2 }) arrayIntersect [_r0, _r1, _r2]], [true, -1, [_r0, _r1, _r2]]] call autotest_fnc_checkEqual;
        [_own, "setOnOffState", 0] call acre_sys_data_fnc_dataEvent;
        private _off = [];
        isNil {
            [_own] call acre_api_fnc_setCurrentRadio;
            _off = [[player] call acrex_relay_fnc_startNetworkCheck, false] call acrex_relay_fnc_getNetworkFindings;
        };
        [format ["radio check: %1 switched off, current radio %2: %3", _own, [] call acre_api_fnc_getCurrentRadio, _off]] call autotest_fnc_log;
        ["radio check: switched off is said so", _off apply { _x select 0 }, [false]] call autotest_fnc_checkEqual;
        private _offered = [];
        isNil {
            private _sending = missionNamespace getVariable ["ACRE_BROADCASTING_RADIOID", ""];
            _offered = [[player] call acrex_relay_fnc_canRadioCheck];
            ACRE_BROADCASTING_RADIOID = _own;
            _offered pushBack ([player] call acrex_relay_fnc_canRadioCheck);
            ACRE_BROADCASTING_RADIOID = _sending;
        };
        ["radio check: offered, but not while talking", _offered, [true, false]] call autotest_fnc_checkEqual;
        ["radio check: in ACRE2's menu of the radios", isClass (configFile >> "CfgVehicles" >> "CAManBase" >> "ACE_SelfActions" >> "ACRE_Interact" >> "acrex_relay_radioCheck" >> "acrex_relay_check_direct")] call autotest_fnc_check;
        player removeItem _own;
        if (_current isNotEqualTo "") then { [_current] call acre_api_fnc_setCurrentRadio };
        player setPosASL _place;
        deleteVehicle _box;
    }, 200],

    ["A link ruled out gets another try", {
        params ["_ctx"];
        if !("ready" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_rx"];
        (_ctx get "ids") params ["_r0", "_r1"];
        acre_sys_signal_signalModel = 2;
        [8] call autotest_fnc_setMax;
        [_tx, _rx] call autotest_fnc_measure;
        private _key = [_r0, _r1, autotest_frequency];
        private _entry = +(acrex_relay_links get _key);
        private _fnc_link = { (acrex_relay_links get _key) select 0 };

        // a wrong answer: stays for now, and is asked for again after ten minutes
        acrex_relay_links set [_key, [-999, _entry select 1, false, diag_tickTime]];
        acrex_relay_linkRetried = -1e6;
        call autotest_fnc_settle;
        ["wrong answer, not asked again right away", call _fnc_link, -999] call autotest_fnc_checkEqual;
        acrex_relay_links set [_key, [-999, _entry select 1, false, diag_tickTime - 700]];
        acrex_relay_linkRetried = -1e6;
        call autotest_fnc_settle;
        ["wrong answer, right again after ten minutes", abs ((call _fnc_link) - (_entry select 0)) < 1, call _fnc_link] call autotest_fnc_check;

        // rejected by LOS Simple, and a slow request before: waits, and Check relay says so
        acrex_relay_rejected = ["", -1e6, 5, diag_tickTime, [0, 0, 0], [0, 0, 0]];
        isNil {
            acrex_relay_links set [_key, [-999, _entry select 1, true, diag_tickTime]];
            acrex_relay_linkRejected pushBack [_key, 2, _entry select 1];
        };
        uiSleep 2;
        ["after a slow request: still waiting", call _fnc_link, -999] call autotest_fnc_checkEqual;
        acrex_relay_rejected set [3, diag_tickTime - 700];
        call autotest_fnc_settle;
        ["after the pause: asked", abs ((call _fnc_link) - (_entry select 0)) < 1, call _fnc_link] call autotest_fnc_check;
        acrex_relay_rejected = ["", -1e6, 0, -1e6, [0, 0, 0], [0, 0, 0]];
    }, 120],

    ["The best-looking way has no contact at the player's end", {
        params ["_ctx"];
        if !("ready" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_rx"];
        (_ctx get "ids") params ["_r0", "_r1", "_r2"];
        acre_sys_signal_signalModel = 2;
        [8] call autotest_fnc_setMax;
        ["before: over r2", ([_tx, _rx] call autotest_fnc_measure) select 1, [_r0, _r1, _r2]] call autotest_fnc_checkEqual;
        [] call autotest_fnc_forget;

        // LOS Simple finds contact from r2 to the receiver, the real model doesn't: its answer is replaced
        private _leg = format ["acrex_relay_%1_%2_0", _r2, _rx];
        private _args = [autotest_frequency, RELAY_POWER, _rx, _tx];
        private _start = diag_tickTime;
        private _answers = [];
        private _ways = [];
        private _asked = [];
        while { diag_tickTime - _start < 40 } do {
            private _answer = [];
            isNil {
                private _value = acrex_relay_legs getOrDefault [_leg, []];
                if (_value isNotEqualTo []) then {
                    _value set [0, -150];
                    _asked pushBackUnique (_value select 1);
                };
                _answer = _args call acrex_relay_fnc_getSignal;
            };
            _answers pushBack _answer;
            private _used = acrex_relay_lastRelayUse get (_tx + ">" + _rx);
            if ((_answer select 0) > 0 && { _ways isEqualTo [] || { (_ways select -1) isNotEqualTo _used } }) then { _ways pushBack _used };
            uiSleep ([0.2, 0.02] select ((_answer select 1) == -992));
        };
        private _first = _answers findIf { (_x select 0) > 0 };
        [format ["ways one after the other %1, first contact in call %2, r2 > receiver asked %3 times in 40 s", _ways, _first + 1, count _asked]] call autotest_fnc_log;
        ["the next best way is used, never over r2", _first > -1 && { _ways findIf { _x isEqualTo _r2 || { _x isEqualType [] && { (_x select -1) == _r2 } } } == -1 }, _ways] call autotest_fnc_check;
        ["held back until then", (_answers select [0, _first max 0]) select { (_x select 1) != -992 }, []] call autotest_fnc_checkEqual;
        ["no gap afterwards, also when the dead leg is asked again", (_answers select [_first max 0, count _answers]) select { (_x select 0) <= 0 }, []] call autotest_fnc_checkEqual;
        ["no change back and forth", count _ways <= 2 && { count (_ways arrayIntersect _ways) == count _ways }, _ways] call autotest_fnc_check;
        [] call autotest_fnc_forget;
    }, 150],

    ["One-way link, connections and Check relay", {
        params ["_ctx"];
        if !("ready" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_rx"];
        (_ctx get "masts") params ["_m0", "_m1", "_m2"];
        (_ctx get "ids") params ["_r0", "_r1", "_r2"];
        acre_sys_signal_signalModel = 1;
        [8] call autotest_fnc_setMax;
        [_m1, false] call acrex_relay_fnc_setRelayActive;
        [_tx, _rx] call autotest_fnc_measure;
        private _min = ([_rx] call acrex_relay_fnc_getSensitivity) select 0;

        // r2 so weak that r0, 4 km away, doesn't hear it, but the receiver next to it does
        private _relay = ((call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _m2 }) select 0;
        private _link = [_r2, _r0, autotest_frequency] call acrex_relay_fnc_getLink;
        _relay set ["power", RELAY_POWER * 10 ^ ((_min - 8 - _link) / 10)];
        private _there = [_tx, _rx] call autotest_fnc_measure;
        private _back = [_rx, _tx] call autotest_fnc_measure;
        private _links = [[_r0, _r2], [_r2, _r0]] apply { [_x select 0, _x select 1, autotest_frequency] call acrex_relay_fnc_getLink };
        [format ["r0 > r2 %1 dBm, r2 > r0 %2 dBm, sensitivity %3 dBm", _links select 0, _links select 1, _min]] call autotest_fnc_log;
        ["one way: r0 reaches r2, r2 doesn't reach r0", _links apply { _x > _min }, [true, false]] call autotest_fnc_checkEqual;
        ["one way: never over the dead link", _back select 1 isNotEqualTo [_r2, _r0], _back] call autotest_fnc_check;

        private _fnc_connections = {
            [_this] call acrex_relay_fnc_getConnections;
            call autotest_fnc_settle;
            [_this] call acrex_relay_fnc_getConnections
        };
        private _of0 = _m0 call _fnc_connections;
        [format ["connections of r0: %1", _of0]] call autotest_fnc_log;
        ["one way: r0 is connected to r2, outgoing only", (_of0 select 0) apply { [_x select 0, _x select 2 > -500, _x select 3 > -500] }, [[_m2, true, false]]] call autotest_fnc_checkEqual;
        private _finding = [_m0, 4] call acrex_relay_fnc_getRelayFindings;
        ["one way: Check relay names the relay", _finding select 0 && { "Mast 2" in (_finding select 1) }, _finding] call autotest_fnc_check;

        _relay set ["power", RELAY_POWER];
        [_m1, true] call acrex_relay_fnc_setRelayActive;
        _of0 = _m0 call _fnc_connections;
        [format ["connections of r0: %1", _of0]] call autotest_fnc_log;
        ["the strongest connection first, both with their names", (_of0 select 0) apply { [_x select 0, _x select 1] }, [[_m1, "Mast 1"], [_m2, "Mast 2"]]] call autotest_fnc_checkEqual;
        _finding = [_m0, 4] call acrex_relay_fnc_getRelayFindings;
        ["Check relay: signal strength of both", _finding select 0 && { "Mast 1" in (_finding select 1) && { "Mast 2" in (_finding select 1) && { "dBm" in (_finding select 1) } } }, _finding] call autotest_fnc_check;
    }, 120],

    ["A transmission only a chain carries: start, limit 1", {
        params ["_ctx"];
        if !("ready" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_rx"];
        (_ctx get "ids") params ["_r0", "_r1", "_r2"];
        private _min = ([_rx] call acrex_relay_fnc_getSensitivity) select 0;
        private _relays = call acrex_relay_fnc_getRelays;
        private _fnc_relay = { private _id = _this; (_relays select { (_x get "id") == _id }) select 0 };
        private _fnc_radio = { (([_this] call acrex_relay_fnc_getAntennas) select 0) params ["_antenna", "", "_pos", "_dir"]; [_pos, _dir, _antenna] };

        {
            _x params ["_model", "_name"];
            acre_sys_signal_signalModel = _model;
            (_r0 call _fnc_relay) set ["power", RELAY_POWER];

            // the transmitter just doesn't reach r1 (2.5 km), r0 just doesn't reach the receiver (4.5 km)
            private _ant0 = [_r0 call _fnc_relay] call acrex_relay_fnc_getRelayAntenna;
            private _ant1 = [_r1 call _fnc_relay] call acrex_relay_fnc_getRelayAntenna;
            private _toR1 = [_tx call _fnc_radio, _ant1, RELAY_POWER] call autotest_fnc_leg;
            uiSleep 0.1;
            private _fromR0 = [_ant0, _rx call _fnc_radio, RELAY_POWER] call autotest_fnc_leg;
            private _mW = RELAY_POWER * 10 ^ ((_min - 3 - _toR1) / 10);
            (_r0 call _fnc_relay) set ["power", RELAY_POWER * 10 ^ ((_min - 2 - _fromR0) / 10)];
            [format ["%1: t > r1 %2 dBm, r0 > b %3 dBm at %4 mW", _name, _toR1, _fromR0, RELAY_POWER]] call autotest_fnc_log;

            [1] call autotest_fnc_setMax;
            [] call autotest_fnc_forget;
            private _one = [_tx, _rx, _mW] call autotest_fnc_measure;
            [_name + ": limit 1, nothing to hear, and no endless waiting", [_one select 0 select 0, _one select 0 select 1 != -992, _one select 1], [0, true, ""]] call autotest_fnc_checkEqual;

            [3] call autotest_fnc_setMax;
            private _chain = [_tx, _rx, _mW] call autotest_fnc_measure;
            [_name + ": limit 3, over a chain", [_chain select 0 select 0 > 0, _chain select 1 isEqualType []], [true, true]] call autotest_fnc_checkEqual;

            // the first call: waits (-992 holds the transmission back) until the chain is there, with and without the map
            {
                _x params ["_map", "_text", "_limit"];
                [_map] call autotest_fnc_forget;
                private _answers = [];
                private _start = diag_tickTime;
                private _heard = [{
                    params ["_args", "_answers"];
                    _answers pushBack (_args call autotest_fnc_ask);
                    (_answers select -1 select 0) > 0
                }, 10, [[autotest_frequency, _mW, _rx, _tx], _answers]] call autotest_fnc_waitFor;
                private _ms = round (1000 * (diag_tickTime - _start));
                [format ["%1, %2: heard after %3 ms, %4 calls", _name, _text, _ms, count _answers]] call autotest_fnc_log;
                [format ["%1, %2: heard within %3 ms", _name, _text, _limit], _heard && { _ms <= _limit }, _ms] call autotest_fnc_check;
                [format ["%1, %2: held back until then", _name, _text], _answers select { _x select 0 <= 0 && { _x select 1 != -992 } }, []] call autotest_fnc_checkEqual;
            } forEach [[false, "relays known", 1000], [true, "first call at all", 3000]];
        } forEach [[1, "LOS Simple"], [2, "LOS Multipath"]];
        (_r0 call _fnc_relay) set ["power", RELAY_POWER];
    }, 200],

    ["Eight relays: requests and time", {
        params ["_ctx"];
        if !("ready" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_rx"];
        { [_x] call acrex_relay_fnc_removeRelay } forEach ((call acrex_relay_fnc_getRelays) apply { _x get "object" });
        for "_i" from 0 to 7 do {
            private _mast = createVehicle ["Land_TTowerSmall_1_F", [2000 + 1300 * floor (_i / 2), 2500 + 1000 * (_i % 2), 0], [], 0, "CAN_COLLIDE"];
            (_ctx get "objects") pushBack _mast;
            [_mast, [["height", 6], ["power", RELAY_POWER]]] call acrex_relay_fnc_addRelay;
        };
        ["eight relays", count (call acrex_relay_fnc_getRelays), 8] call autotest_fnc_checkEqual;

        private _args = [autotest_frequency, RELAY_POWER, _rx, _tx];
        {
            _x params ["_model", "_name", "_stages"];
            acre_sys_signal_signalModel = _model;
            [8] call autotest_fnc_setMax;
            [true] call autotest_fnc_forget;
            private _before = acrex_relay_linkRequests;
            private _open = 0;
            _args call autotest_fnc_ask;
            private _start = diag_tickTime;
            private _done = [{
                _open = _open max count acrex_relay_linkOpen;
                acrex_relay_linkQueue isEqualTo [] && { acrex_relay_linkOpen isEqualTo [] && { acrex_relay_linkRejected isEqualTo [] } }
            }, 60] call autotest_fnc_waitFor;
            private _ms = round (1000 * (diag_tickTime - _start));
            private _frequencies = count acrex_relay_linkFrequencies;
            private _requests = acrex_relay_linkRequests - _before;
            [format ["%1: map of 8 relays and %2 frequencies: %3 requests in %4 ms, at most %5 at a time", _name, _frequencies, _requests, _ms, _open]] call autotest_fnc_log;
            [_name + ": map complete", _done] call autotest_fnc_check;
            [_name + ": few requests at a time", _open <= 4, _open] call autotest_fnc_check;
            [_name + ": 56 links, each asked once per step", _requests, 56 * _stages * _frequencies] call autotest_fnc_checkEqual;

            {
                [_x] call autotest_fnc_setMax;
                [_tx, _rx] call autotest_fnc_measure;
                private _fnc_time = {
                    private _again = _this;
                    private _ms = 0;
                    isNil {
                        private _start = diag_tickTime;
                        for "_i" from 1 to 200 do {
                            if (_again) then { acrex_relay_chains deleteAt (_tx + ">" + _rx) };
                            _args call acrex_relay_fnc_getSignal;
                        };
                        _ms = (diag_tickTime - _start) * 1000 / 200;
                    };
                    _ms
                };
                private _kept = false call _fnc_time;
                private _search = true call _fnc_time;
                [format ["%1, limit %2: %3 ms per call, %4 ms with a search for the best way (once a second at most)", _name, _x, _kept toFixed 2, _search toFixed 2]] call autotest_fnc_log;
                [format ["%1, limit %2: a call with a search takes less than 10 ms", _name, _x], _search < 10, _search] call autotest_fnc_check;
            } forEach [1, 2, 3, 8];
        } forEach [[1, "LOS Simple", 1], [2, "LOS Multipath", 2]];
    }, 200],

    ["Simple and Tuned: every relay of a chain has to forward the frequency", {
        params ["_ctx"];
        if !("ready" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_rx"];
        { [_x] call acrex_relay_fnc_removeRelay } forEach ((call acrex_relay_fnc_getRelays) apply { _x get "object" });
        acre_sys_signal_signalModel = 1;
        [8] call autotest_fnc_setMax;

        // one PRC-152 per relay, on the ground beside them
        private _before = [] call acre_api_fnc_getCurrentRadioList;
        for "_i" from 1 to 3 do { player addItemToBackpack "ACRE_PRC152" };
        private _fnc_new = { (([] call acre_api_fnc_getCurrentRadioList) - _this) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" } };
        [{ count ((_this select 0) call (_this select 1)) >= 3 }, 30, [_before, _fnc_new]] call autotest_fnc_waitFor;
        private _radios = _before call _fnc_new;
        ["three PRC-152 with IDs", count _radios, 3] call autotest_fnc_checkEqual;
        if (count _radios < 3) exitWith { { player removeItem _x } forEach _radios };
        private _holder = objNull;
        isNil {
            _holder = createVehicle ["GroundWeaponHolder", [4000, 3100, 0], [], 0, "CAN_COLLIDE"];
            { _holder addItemCargoGlobal [_x, 1]; player removeItem _x } forEach _radios;
        };
        (_ctx get "objects") pushBack _holder;
        private _moved = [{
            params ["_radios", "_holder"];
            _radios findIf { private _o = [_x] call acre_sys_radio_fnc_getRadioObject; isNil "_o" || { _o isNotEqualTo _holder } } == -1
        }, 20, [_radios, _holder]] call autotest_fnc_waitFor;
        ["they lie on the ground", _moved] call autotest_fnc_check;

        private _fnc_channel = { params ["_radio", "_channel"]; [_radio, _channel] call acre_api_fnc_setRadioChannel; uiSleep 0.6 };
        private _fnc_data = { params ["_radio", "_key"]; ([_radio, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable _key };
        private _channel = [_tx] call acre_api_fnc_getRadioChannel;
        private _other = _channel + 1;
        { [_x, _channel] call _fnc_channel } forEach _radios;
        ["the relays' radios are on the frequency", _radios apply { [_x, "frequencyTX"] call _fnc_data }, [autotest_frequency, autotest_frequency, autotest_frequency]] call autotest_fnc_checkEqual;

        private _masts = [];
        private _ids = [];
        {
            private _mast = createVehicle ["Land_TTowerSmall_1_F", _x, [], 0, "CAN_COLLIDE"];
            (_ctx get "objects") pushBack _mast;
            _masts pushBack _mast;
            private _radio = _radios select _forEachIndex;
            private _factor = RELAY_POWER / ([_radio, "power"] call _fnc_data);
            [_mast, [["height", 6], ["radio", _radio], ["powerFactor", _factor], ["mode", "tuned"], ["name", format ["Tuned %1", _forEachIndex]]]] call acrex_relay_fnc_addRelay;
            _ids pushBack ((((call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _mast }) select 0) get "id");
        } forEach [[2000, 3000, 0], [4000, 3000, 0], [6000, 3000, 0]];
        _ids params ["_r0", "_r1", "_r2"];
        _radios params ["_radio0", "_radio1", "_radio2"];
        _ctx set ["tunedMasts", _masts];
        _ctx set ["tunedIds", _ids];
        _ctx set ["tunedRadios", _radios];
        private _fnc_way = { ([_tx, _rx] call autotest_fnc_measure) select 1 };

        {
            _x params ["_model", "_name"];
            acre_sys_signal_signalModel = _model;
            [true] call autotest_fnc_forget;
            [_name + ": all tuned to the frequency", call _fnc_way, [_r0, _r1, _r2]] call autotest_fnc_checkEqual;
            [_radio1, _other] call _fnc_channel;
            private _without = [_tx, _rx] call autotest_fnc_measure;
            [_name + ": the middle one on another channel, not in the chain", _without select 1, [_r0, _r2]] call autotest_fnc_checkEqual;
            [_name + ": still contact", (_without select 0 select 0) > 0, _without] call autotest_fnc_check;
            [_radio1, _channel] call _fnc_channel;
            [_name + ": back on the channel, in the chain again", call _fnc_way, [_r0, _r1, _r2]] call autotest_fnc_checkEqual;
        } forEach [[2, "LOS Multipath"], [1, "LOS Simple"]];

        // links that are known aren't calculated again
        private _requests = acrex_relay_linkRequests;
        [_radio1, _other] call _fnc_channel;
        call autotest_fnc_settle;
        [_radio1, _channel] call _fnc_channel;
        call autotest_fnc_settle;
        ["channel changed and back: no request for the map", acrex_relay_linkRequests - _requests, 0] call autotest_fnc_checkEqual;

        // a mixed chain: what a Simple relay's radio is set to doesn't matter
        [_radio1, _other] call _fnc_channel;
        [_masts select 1, [["mode", "simple"]]] call acrex_relay_fnc_updateRelay;
        ["mixed: the middle one Simple and on another channel, in the chain", call _fnc_way, [_r0, _r1, _r2]] call autotest_fnc_checkEqual;
        [_radio1, "setOnOffState", 0] call acre_sys_data_fnc_dataEvent;
        ["mixed: its radio switched off, not in the chain", call _fnc_way, [_r0, _r2]] call autotest_fnc_checkEqual;
        [_radio1, "setOnOffState", 1] call acre_sys_data_fnc_dataEvent;
        [_masts select 1, [["mode", "tuned"]]] call acrex_relay_fnc_updateRelay;
        ["back to Tuned on another channel: not in the chain", call _fnc_way, [_r0, _r2]] call autotest_fnc_checkEqual;

        // only one left, also with a single relay per transmission; then none
        [_radio0, _other] call _fnc_channel;
        ["one relay on the frequency: only that one", call _fnc_way, _r2] call autotest_fnc_checkEqual;
        [1] call autotest_fnc_setMax;
        ["limit 1: the relay on the frequency", call _fnc_way, _r2] call autotest_fnc_checkEqual;
        [_radio2, _other] call _fnc_channel;
        {
            [_x] call autotest_fnc_setMax;
            private _none = [_tx, _rx] call autotest_fnc_measure;
            [format ["limit %1, none on the frequency: nothing to hear, no waiting", _x], [_none select 0 select 0, (_none select 0 select 1) != -992, _none select 1], [0, true, ""]] call autotest_fnc_checkEqual;
        } forEach [1, 8];
        { [_x, _channel] call _fnc_channel } forEach _radios;
        ["all back on the frequency", call _fnc_way, [_r0, _r1, _r2]] call autotest_fnc_checkEqual;
        _ctx set ["tunedReady", true];
    }, 300],

    ["Tuned: frequency changed during a call, connections, power of the radio that forwards", {
        params ["_ctx"];
        if !("tunedReady" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_rx"];
        (_ctx get "tunedRadios") params ["_radio0", "_radio1", "_radio2"];
        (_ctx get "tunedIds") params ["_r0", "_r1", "_r2"];
        private _masts = _ctx get "tunedMasts";
        private _channel = [_tx] call acre_api_fnc_getRadioChannel;
        private _other = _channel + 1;
        acre_sys_signal_signalModel = 1;
        [8] call autotest_fnc_setMax;

        // asked every 0.2 s as in a call; the change comes after 2 s: [[seconds since the change, quality, way], ...]
        private _fnc_call = {
            params ["_change", "_seconds"];
            [_tx, _rx] call autotest_fnc_measure;
            private _course = [];
            private _start = diag_tickTime + 2;
            private _changed = false;
            while { diag_tickTime < _start + _seconds } do {
                if (!_changed && { diag_tickTime >= _start }) then { _changed = true; call _change };
                private _answer = [autotest_frequency, RELAY_POWER, _rx, _tx] call autotest_fnc_ask;
                _course pushBack [diag_tickTime - _start, _answer select 0, acrex_relay_lastRelayUse getOrDefault [_tx + ">" + _rx, "?"]];
                uiSleep 0.2;
            };
            _course
        };
        private _course = [{ [_radio1, _other] call acre_api_fnc_setRadioChannel }, 4] call _fnc_call;
        ["the middle relay tuned away during a call: no gap", _course select { (_x select 1) <= 0 }, []] call autotest_fnc_checkEqual;
        private _over = _course select { (_x select 2) isEqualType [] && { _r1 in (_x select 2) } };
        ["the call goes over it before", _over findIf { (_x select 0) < 0 } > -1] call autotest_fnc_check;
        ["the call leaves it within 1.5 s", _over select { (_x select 0) > 1.5 }, []] call autotest_fnc_checkEqual;
        _course = [{ { [_x, _other] call acre_api_fnc_setRadioChannel } forEach [_radio0, _radio2] }, 4] call _fnc_call;
        ["all tuned away during a call: heard until then", _course select { (_x select 0) < 0 && { (_x select 1) <= 0 } }, []] call autotest_fnc_checkEqual;
        ["all tuned away: silent after 1.5 s", _course select { (_x select 0) > 1.5 && { (_x select 1) > 0 } }, []] call autotest_fnc_checkEqual;

        // connections: only relays with a frequency in common
        private _fnc_connections = {
            private _mast = _this;
            uiSleep 0.6;
            [_mast] call acrex_relay_fnc_getConnections;
            call autotest_fnc_settle;
            ([_mast] call acrex_relay_fnc_getConnections) params ["_found", "_pending"];
            [format ["connections of %1: %2, pending %3", _masts find _mast, _found, _pending]] call autotest_fnc_log;
            private _with = _found apply { _masts find (_x select 0) };
            _with sort true;
            _with
        };
        { [_x, _channel] call acre_api_fnc_setRadioChannel } forEach [_radio0, _radio2];
        ["connections of the first: not with the one on another channel", (_masts select 0) call _fnc_connections, [2]] call autotest_fnc_checkEqual;
        ["connections of the one on another channel: none", (_masts select 1) call _fnc_connections, []] call autotest_fnc_checkEqual;
        [_masts select 1, [["mode", "simple"]]] call acrex_relay_fnc_updateRelay;
        ["Simple on another channel: connected to both", (_masts select 1) call _fnc_connections, [0, 2]] call autotest_fnc_checkEqual;
        ["and the first one to it", (_masts select 0) call _fnc_connections, [1, 2]] call autotest_fnc_checkEqual;

        // a relay with two radios: the one on the frequency counts. The middle relay gets the racks of a tower
        private _tower = objNull;
        isNil {
            _tower = createVehicle ["acrex_relay_large", [4000, 5000, 0], [], 0, "CAN_COLLIDE"];
            _tower setVariable ["acrex_relay_radio1", "ACRE_PRC117F"];
            _tower setVariable ["acrex_relay_channel1", _other];
            _tower setVariable ["acrex_relay_radio2", "ACRE_PRC148"];
            _tower setVariable ["acrex_relay_channel2", _channel];
            _tower setVariable ["acrex_relay_radio3", ""];
        };
        (_ctx get "objects") pushBack _tower;
        private _ready = [{ count ((_this getVariable ["acrex_relay_rackObject", objNull]) getVariable ["acrex_relay_channelsDone", []]) == 2 }, 60, _tower] call autotest_fnc_waitFor;
        ["tower with two radios within 60 s", _ready] call autotest_fnc_check;
        if (!_ready) exitWith {};
        private _terminal = _tower getVariable ["acrex_relay_rackObject", objNull];
        [_tower, false] call acrex_relay_fnc_setRelayActive;
        [_masts select 1, [["mode", "tuned"], ["radio", ""], ["rackObject", _terminal]]] call acrex_relay_fnc_updateRelay;
        private _relay = ((call acrex_relay_fnc_getRelays) select { (_x get "id") == _r1 }) select 0;
        uiSleep 1.2;    // its radios are stored for a second
        private _own = [_relay] call acrex_relay_fnc_getRelayRadios;
        // a rack radio has more power than the same one in the hand. The stronger one gets the power of the other relays: with
        // more, the leg to this relay is the weakest one and the last relay isn't needed
        private _ownPowers = _own apply { ([_x, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "power" };
        [format ["power of the rack radios: %1 mW", _ownPowers]] call autotest_fnc_log;
        [_masts select 1, [["powerFactor", RELAY_POWER / selectMax _ownPowers]]] call acrex_relay_fnc_updateRelay;
        uiSleep 1.2;
        private _fnc_own = { private _class = _this; (_own select { ([_x] call acre_api_fnc_getBaseRadio) == _class }) param [0, ""] };
        private _p117 = "ACRE_PRC117F" call _fnc_own;
        private _p148 = "ACRE_PRC148" call _fnc_own;
        private _fnc_radio = { private _radio = [_relay, autotest_frequency, "", ""] call acrex_relay_fnc_getForwardRadio; if (isNil "_radio") then { "none" } else { _radio } };
        // the power in the signature of the link to the last relay
        private _fnc_power = { ((acrex_relay_links getOrDefault [[_r1, _r2, autotest_frequency], [0, []]]) select 1) param [3, -1] };

        ["two radios, the second one on the frequency: in the chain", ([_tx, _rx] call autotest_fnc_measure) select 1, [_r0, _r1, _r2]] call autotest_fnc_checkEqual;
        ["the PRC-148 forwards", call _fnc_radio, _p148] call autotest_fnc_checkEqual;
        private _power148 = [_relay, _p148] call acrex_relay_fnc_getRelayPower;
        private _power117 = [_relay, _p117] call acrex_relay_fnc_getRelayPower;
        private _link148 = [_r1, _r2, autotest_frequency] call acrex_relay_fnc_getLink;
        [format ["power %1 mW (PRC-148), %2 mW (PRC-117F)", _power148, _power117]] call autotest_fnc_log;
        ["the radios differ in power", _power148 != _power117] call autotest_fnc_check;
        ["the link has its power", call _fnc_power, _power148] call autotest_fnc_checkEqual;

        [_p148, _other] call acre_api_fnc_setRadioChannel;
        [_p117, _channel] call acre_api_fnc_setRadioChannel;
        uiSleep 0.6;
        ["channels swapped: still in the chain", ([_tx, _rx] call autotest_fnc_measure) select 1, [_r0, _r1, _r2]] call autotest_fnc_checkEqual;
        ["the PRC-117F forwards", call _fnc_radio, _p117] call autotest_fnc_checkEqual;
        ["the link has the other power", call _fnc_power, _power117] call autotest_fnc_checkEqual;
        private _gain = ([_r1, _r2, autotest_frequency] call acrex_relay_fnc_getLink) - _link148;
        private _wanted = 10 * log (_power117 / _power148);
        ["the link is calculated again, stronger by the power", abs (_gain - _wanted) < 1, [_gain, _wanted]] call autotest_fnc_check;

        // the radio on the frequency off: the other one doesn't take over
        [_p117, "setOnOffState", 0] call acre_sys_data_fnc_dataEvent;
        ["radio on the frequency switched off: not in the chain", ([_tx, _rx] call autotest_fnc_measure) select 1, [_r0, _r2]] call autotest_fnc_checkEqual;
        [_tower, true] call acrex_relay_fnc_removeRelay;
    }, 300],

    ["Eight relays with three rack radios each: time per call", {
        params ["_ctx"];
        if !("ready" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_rx"];
        { [_x] call acrex_relay_fnc_removeRelay } forEach ((call acrex_relay_fnc_getRelays) apply { _x get "object" });
        private _channel = [_tx] call acre_api_fnc_getRadioChannel;

        // the racks of one tower for all eight: every relay asks ACRE2 about its radios itself, as with eight towers.
        // Tuned: only the last radio is on the frequency, so all three are looked at
        private _tower = objNull;
        isNil {
            _tower = createVehicle ["acrex_relay_large", [4000, 5500, 0], [], 0, "CAN_COLLIDE"];
            { _tower setVariable [format ["acrex_relay_channel%1", _forEachIndex + 1], _x] } forEach [_channel + 1, _channel + 2, _channel];
        };
        (_ctx get "objects") pushBack _tower;
        private _ready = [{ count ((_this getVariable ["acrex_relay_rackObject", objNull]) getVariable ["acrex_relay_channelsDone", []]) == 3 }, 60, _tower] call autotest_fnc_waitFor;
        ["tower with three radios within 60 s", _ready] call autotest_fnc_check;
        if (!_ready) exitWith {};
        [_tower, false] call acrex_relay_fnc_setRelayActive;
        private _terminal = _tower getVariable ["acrex_relay_rackObject", objNull];

        private _masts = [];
        for "_i" from 0 to 7 do {
            private _mast = createVehicle ["Land_TTowerSmall_1_F", [2000 + 1300 * floor (_i / 2), 2500 + 1000 * (_i % 2), 0], [], 0, "CAN_COLLIDE"];
            (_ctx get "objects") pushBack _mast;
            _masts pushBack _mast;
            [_mast, [["height", 6], ["rackObject", _terminal], ["powerFactor", RELAY_POWER / 20000]]] call acrex_relay_fnc_addRelay;
        };
        uiSleep 1.2;

        private _args = [autotest_frequency, RELAY_POWER, _rx, _tx];
        acre_sys_signal_signalModel = 1;
        {
            private _mode = _x;
            { [_x, [["mode", _mode]]] call acrex_relay_fnc_updateRelay } forEach _masts;
            private _forward = { !isNil { [_x, autotest_frequency, "", ""] call acrex_relay_fnc_getForwardRadio } } count (call acrex_relay_fnc_getRelays);
            [_mode + ": all eight forward the frequency", _forward, 8] call autotest_fnc_checkEqual;
            {
                private _limit = _x;
                [_limit] call autotest_fnc_setMax;
                [_tx, _rx] call autotest_fnc_measure;
                private _times = [false, true] apply {
                    private _again = _x;
                    private _ms = 0;
                    isNil {
                        private _start = diag_tickTime;
                        for "_i" from 1 to 200 do {
                            if (_again) then { acrex_relay_chains deleteAt (_tx + ">" + _rx) };
                            _args call acrex_relay_fnc_getSignal;
                        };
                        _ms = (diag_tickTime - _start) * 1000 / 200;
                    };
                    _ms
                };
                _times params ["_kept", "_search"];
                [format ["%1, limit %2: %3 ms per call, %4 ms with a search for the best way (once a second at most)", _mode, _limit, _kept toFixed 2, _search toFixed 2]] call autotest_fnc_log;
                [format ["%1, limit %2: a call with a search takes less than 10 ms", _mode, _limit], _search < 10, _search] call autotest_fnc_check;
            } forEach [1, 3, 8];
        } forEach ["simple", "tuned"];

        // what a call asks each relay, with the old functions and the new ones: ms for eight relays
        call compile preprocessFileLineNumbers "tests\oldRelayFunctions.sqf";
        private _fnc_time = {
            params ["_fnc_radio", "_fnc_antenna"];
            private _relays = call acrex_relay_fnc_getRelays;
            private _ms = 0;
            isNil {
                private _start = diag_tickTime;
                for "_i" from 1 to 500 do {
                    {
                        private _radio = [_x, autotest_frequency, _rx, _tx] call _fnc_radio;
                        if (isNil "_radio") then { _radio = "" };
                        [_x, _radio] call _fnc_antenna;
                    } forEach _relays;
                };
                _ms = (diag_tickTime - _start) * 1000 / 500;
            };
            _ms
        };
        private _fnc_both = {
            // three times in turn, the lowest ones: whatever else the game does only makes them longer
            private _old = 1e6;
            private _new = 1e6;
            for "_i" from 1 to 3 do {
                _old = _old min ([autotest_old_fnc_getForwardRadio, autotest_old_fnc_getRelayAntenna] call _fnc_time);
                uiSleep 0.1;
                _new = _new min ([acrex_relay_fnc_getForwardRadio, acrex_relay_fnc_getRelayAntenna] call _fnc_time);
                uiSleep 0.1;
            };
            [_old, _new]
        };
        (call _fnc_both) params ["_oldMs", "_newMs"];
        [format ["eight towers, three radios each: %1 ms with the old functions, %2 ms with the new ones", _oldMs toFixed 3, _newMs toFixed 3]] call autotest_fnc_log;
        [_tower, true] call acrex_relay_fnc_removeRelay;

        // the same with eight racks, each with one radio over its own antenna
        { [_x] call acrex_relay_fnc_removeRelay } forEach _masts;
        private _boxes = [];
        for "_i" from 0 to 7 do {
            private _box = createVehicle ["Box_NATO_Equip_F", [2000 + 1300 * floor (_i / 2), 2500 + 1000 * (_i % 2), 0], [], 0, "CAN_COLLIDE"];
            _box allowDamage false;
            (_ctx get "objects") pushBack _box;
            _boxes pushBack _box;
            [_box, [["slots", 1], ["modes", ["relay"]]]] call acrex_racks_fnc_initRack;
            [_box, 0, "ACRE_PRC152"] call acrex_racks_fnc_createRadio;
        };
        private _there = [{ _this findIf { !("_id_" in (([_x] call acrex_racks_fnc_getRadios) param [0, ""])) } == -1 }, 90, _boxes] call autotest_fnc_waitFor;
        ["eight racks with a radio within 90 s", _there] call autotest_fnc_check;
        uiSleep 1.2;
        ["all eight are relays and forward the frequency", { !isNil { [_x, autotest_frequency, _rx, _tx] call acrex_relay_fnc_getForwardRadio } } count (call acrex_relay_fnc_getRelays), 8] call autotest_fnc_checkEqual;
        (call _fnc_both) params ["", "_rackMs"];
        [format ["eight racks with one radio each: %1 ms with the new functions", _rackMs toFixed 3]] call autotest_fnc_log;
        // a whole call took up to 3 ms with ten relays: 10 % of that
        ["towers: at most 0.3 ms more for eight relays than before", _newMs - _oldMs < 0.3, [_oldMs, _newMs]] call autotest_fnc_check;
        // a rack can do more than a tower of v0.1.0 (mode per slot, its own or an external antenna): 0.52 ms more for eight on 2026-12-17.
        // One transmission is asked for five times a second
        ["racks: at most 1 ms more than eight towers before", _rackMs > 0 && { _rackMs - _oldMs < 1 }, [_oldMs, _rackMs]] call autotest_fnc_check;
        { deleteVehicle _x } forEach _boxes;
    }, 300],

    ["Coverage map: the connection marked as used is the one a transmission takes", {
        params ["_ctx"];
        if !("tunedReady" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_rx"];
        private _radios = _ctx get "tunedRadios";
        private _radio1 = _radios select 1;
        private _channel = [_tx] call acre_api_fnc_getRadioChannel;
        { [_x] call acrex_relay_fnc_removeRelay } forEach ((call acrex_relay_fnc_getRelays) apply { _x get "object" });
        { [_x, _channel] call acre_api_fnc_setRadioChannel } forEach _radios;
        autotest_direct = [0, -150];

        // the same distance from each one to the next, so a relay left out doubles a leg
        private _masts = [];
        private _ids = [];
        {
            private _mast = createVehicle ["Land_TTowerSmall_1_F", [_x, 3000, 0], [], 0, "CAN_COLLIDE"];
            (_ctx get "objects") pushBack _mast;
            _masts pushBack _mast;
            [_mast, [["height", 6], ["radio", _radios select _forEachIndex], ["mode", "tuned"], ["name", format ["Row %1", _forEachIndex]]]] call acrex_relay_fnc_addRelay;
            _ids pushBack ((((call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _mast }) select 0) get "id");
        } forEach [2750, 4000, 5250];
        _ids params ["_r0", "_r1", "_r2"];
        uiSleep 1.2;

        // the coverage map's transmitter and receiver: the antennas of the two radios
        if (isNil "acrex_debug_initDone") then { [] call acrex_debug_fnc_coverageInit };
        [{ !acrex_debug_busy }, 60] call autotest_fnc_waitFor;
        private _state = [acrex_debug_radioIndex, acrex_debug_power, acrex_debug_height, missionNamespace getVariable ["acrex_debug_txPos", 0], missionNamespace getVariable ["acrex_debug_rxPos", 0]];
        private _fnc_end = { (([_this] call acrex_relay_fnc_getAntennas) select 0) params ["_antenna", "", "_pos", "_dir"]; [_pos, _dir, _antenna] };
        private _txEnd = _tx call _fnc_end;
        private _rxEnd = _rx call _fnc_end;
        acrex_debug_radioIndex = 2;
        acrex_debug_height = 1.5;
        acrex_debug_txPos = (_txEnd select 0) vectorAdd [0, 0, -1.5];
        acrex_debug_rxPos = (_rxEnd select 0) vectorAdd [0, 0, -1.5];
        (acrex_debug_radios select 2) params ["", "_min", "_max", "_antenna", "_frequency"];
        ["same radio: antenna at both ends, frequency", [_txEnd select 2, _rxEnd select 2, _frequency], [_antenna, _antenna, autotest_frequency]] call autotest_fnc_checkEqual;

        // so much power that the next one is reached, and the one after it isn't: the limit lies in the middle between both
        private _fnc_power = {
            params ["_from", "_near", "_far"];
            private _a = [_from, _near, 1] call autotest_fnc_leg;
            private _b = [_from, _far, 1] call autotest_fnc_leg;
            [format ["1 mW: %1 dBm to the next one, %2 dBm to the one after it", _a, _b]] call autotest_fnc_log;
            ["the next one is reached better", _a > _b + 1 && { _b > -500 }, [_a, _b]] call autotest_fnc_check;
            10 ^ ((_min - (_a + _b) / 2) / 10)
        };
        private _fnc_setPower = { // [power of the transmitter, of the three relays] in mW, times a factor
            params ["_powers", "_by"];
            autotest_txPower = (_powers select 0) * _by;
            acrex_debug_power = autotest_txPower;
            {
                private _own = ([_radios select _forEachIndex, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "power";
                [_x, [["powerFactor", (_powers select (_forEachIndex + 1)) * _by / _own]]] call acrex_relay_fnc_updateRelay;
            } forEach _masts;
        };
        // both ways to ask: [quality, relay IDs], and the whole list of the coverage map
        private _fnc_compare = {
            params ["_text"];
            uiSleep 0.6;
            ([_tx, _rx, autotest_txPower] call autotest_fnc_measure) params ["_signal", "_way"];
            if !(_way isEqualType []) then { _way = [_way] - [""] };
            [] call acrex_debug_fnc_coveragePaths;
            private _relays = call acrex_relay_fnc_getRelays;
            private _used = (acrex_debug_paths select { _x select 5 }) param [0, [-1, [], [], [], 0]];
            private _usedIds = (_used select 1) apply { (_relays select parseNumber (_x select [1])) get "id" };
            [format ["%1: the transmission %2 over %3, the coverage map %4 over %5, its legs %6", _text, _signal, _way, _used select 0, _usedIds, _used select 2]] call autotest_fnc_log;
            [_text + ": the same relays", _usedIds, _way] call autotest_fnc_checkEqual;
            // a connection without contact for LOS Simple isn't calculated (-2): for a transmission that is no contact, 0
            [_text + ": the same quality", (_used select 0) != -1 && { abs (((_used select 0) max 0) - (_signal select 0)) < 0.01 }, [_used select 0, _signal select 0]] call autotest_fnc_check;
            [_signal select 0, _way, acrex_debug_paths]
        };

        {
            _x params ["_model", "_name"];
            acre_sys_signal_signalModel = _model;
            [_radio1, _channel] call acre_api_fnc_setRadioChannel;
            [true] call autotest_fnc_forget;
            private _ends = [_txEnd] + ((call acrex_relay_fnc_getRelays) apply { [_x] call acrex_relay_fnc_getRelayAntenna }) + [_rxEnd];
            private _powers = [0, 1, 2] apply { [_ends select _x, _ends select (_x + 1), _ends select (_x + 2)] call _fnc_power };
            // the last one has only the receiver: quality 0.5
            _powers pushBack (10 ^ (((_min + _max) / 2 - ([_ends select 3, _ends select 4, 1] call autotest_fnc_leg)) / 10));

            [_powers, 1] call _fnc_setPower;
            [3] call autotest_fnc_setMax;
            ([_name + ", limit 3, three in a row"] call _fnc_compare) params ["_quality", "_way", "_paths"];
            [_name + ": over all three, in order", [_quality > 0, _way], [true, [_r0, _r1, _r2]]] call autotest_fnc_checkEqual;
            // the map and a transmission count the loss per relay the same way
            [15] call autotest_fnc_setLoss;
            ([_name + ", with 15 % loss per relay"] call _fnc_compare) params ["_lossy", "_lossyWay"];
            [_name + ": the loss of three relays", [_lossyWay, abs (_lossy - ([_quality, 3, 0.15] call acrex_relay_fnc_applyLoss)) < 0.01], [_way, true], [_quality, _lossy]] call autotest_fnc_checkEqual;
            [0] call autotest_fnc_setLoss;
            [_name + ": all three are needed, nothing shorter has contact", _paths select { (_x select 4) < 3 && { (_x select 0) > 0 } }, []] call autotest_fnc_checkEqual;

            // the route on the map: its four legs in order, the weakest one marked
            private _legs = (_paths select { _x select 5 }) select 0 select 2;
            private _texts = [0, 1, 2, 3] apply { markerText format ["acrex_debug_pathLeg_%1", _x] };
            [format ["%1: on the map %2", _name, _texts]] call autotest_fnc_log;
            [_name + ": the legs on the map, in order", _texts apply { (_x splitString " ") select [0, 4] },
                [["1.", "TX", ">", "R0"], ["2.", "R0", ">", "R1"], ["3.", "R1", ">", "R2"], ["4.", "R2", ">", "RX"]]] call autotest_fnc_checkEqual;
            private _weakest = localize "STR_acrex_debug_path_weakest";
            [_name + ": the weakest one is marked", _texts apply { _weakest in _x }, _legs apply { _x == selectMin _legs }] call autotest_fnc_checkEqual;

            [2] call autotest_fnc_setMax;
            ([_name + ", limit 2"] call _fnc_compare) params ["_quality", "", "_paths"];
            [_name + ": limit 2, no contact and no longer chain in the list", [_quality, _paths select { (_x select 4) > 2 }], [0, []]] call autotest_fnc_checkEqual;

            // the middle one Tuned to another channel: no contact; with four times the power the others do without it
            [3] call autotest_fnc_setMax;
            [_radio1, _channel + 1] call acre_api_fnc_setRadioChannel;
            ([_name + ", the middle one on another channel"] call _fnc_compare) params ["_quality", "", "_paths"];
            [_name + ": no contact, and nothing over the middle one in the list", [_quality, _paths select { "R1" in (_x select 1) }], [0, []]] call autotest_fnc_checkEqual;
            [_powers, 4] call _fnc_setPower;
            ([_name + ", the middle one on another channel, more power"] call _fnc_compare) params ["_quality", "_way"];
            [_name + ": contact without the middle one", [_quality > 0, _r1 in _way], [true, false]] call autotest_fnc_checkEqual;
        } forEach [[1, "LOS Simple"], [2, "LOS Multipath"]];

        [_radio1, _channel] call acre_api_fnc_setRadioChannel;
        [] call acrex_debug_fnc_coverageClear;
        _state params ["_radioIndex", "_power", "_height", "_txPos", "_rxPos"];
        acrex_debug_radioIndex = _radioIndex;
        acrex_debug_power = _power;
        acrex_debug_height = _height;
        if (_txPos isEqualTo 0) then { acrex_debug_txPos = nil } else { acrex_debug_txPos = _txPos };
        if (_rxPos isEqualTo 0) then { acrex_debug_rxPos = nil } else { acrex_debug_rxPos = _rxPos };
        hintSilent "";
    }, 300],

    ["Cleanup", {
        params ["_ctx"];
        { [_x] call acrex_relay_fnc_removeRelay } forEach ((call acrex_relay_fnc_getRelays) apply { _x get "object" });
        { deleteVehicle _x } forEach (_ctx getOrDefault ["objects", []]);
        { player removeItem _x } forEach (_ctx getOrDefault ["radios", []]);
        if (_ctx getOrDefault ["addedBackpack", false]) then { removeBackpack player };
        acre_sys_signal_signalModel = _ctx get "model";
        acrex_relay_directSignalFunc = _ctx get "directFunc";
        acrex_relay_trackRelayUse = _ctx get "trackRelayUse";
        [_ctx get "maxRelays"] call autotest_fnc_setMax;
        [_ctx get "loss"] call autotest_fnc_setLoss;
        player setPosASL (_ctx get "playerPos");
        ["no relays left", [{ (call acrex_relay_fnc_getRelays) isEqualTo [] }, 5] call autotest_fnc_waitFor] call autotest_fnc_check;
    }]
]
