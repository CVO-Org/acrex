/*
* Author: Zorn
* Suite: relays at random places on real terrain (Livonia). Per seed nine towers with their rack radios, Simple and Tuned
* mixed and some Tuned ones on other channels, and two radios on the ground, further apart with every seed. The first seed
* comes once more at the end: the same places, and the time per call late in a mission. Nobody knows
* beforehand whether there is contact, so the tests check what has to hold everywhere: the signal is never worse than the
* direct one or the best single relay, the coverage map shows the route a transmission takes, and once there is contact it
* stays. With the multipath model the signal function doesn't ask for a relay or a direct path that LOS Simple finds no
* contact for while another one has contact (such requests can take seconds): those don't count as better ones here, and the
* log says how often that happened. The places only depend on the seed and are in the log: the same seed gives the same places again.
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* [["relayRandom"]] spawn autotest_fnc_runAll;
*
* Public: No
*/

#define MULTIPATH 2
#define RELAYS 9
#define RELAY_DISTANCE 600
#define EYE 1.5
#define POWER 5000
#define TOLERANCE 0.02
// [seed, metres between the two radios]
#define SEEDS [[1, 6000], [2, 9500], [3, 12000], [4, 14000], [1, 6000]]

private _fnc_seed = {
    params ["_ctx"];
    if !("radios" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
    private _round = _ctx getOrDefault ["round", 0];
    _ctx set ["round", _round + 1];
    (SEEDS select _round) params ["_seed", "_distance"];
    (_ctx get "radios") params ["_a", "_b"];
    ["the relays of the round before are gone", _ctx call (_ctx get "clear")] call autotest_fnc_check;
    3 call (_ctx get "setMax");

    // the places
    private _n = 0;
    private _fnc_random = { _n = _n + 1; (_seed * 10000 + _n) random _this };
    private _fnc_place = { // [free of trees]: a place on land, not in a building
        params ["_open"];
        private _pos = [];
        for "_try" from 1 to 500 do {
            _pos = [300 + ((worldSize - 600) call _fnc_random), 300 + ((worldSize - 600) call _fnc_random), 0];
            if (surfaceIsWater _pos || { ((surfaceNormal _pos) select 2) < 0.9 }) then { continue };
            if ((nearestTerrainObjects [_pos, ["BUILDING", "HOUSE", "CHURCH", "CHAPEL", "BUNKER", "FORTRESS", "TRANSMITTER", "WATERTOWER", "ROCK", "ROCKS", "RUIN", "WALL", "FENCE"], 15, false, true]) isNotEqualTo []) then { continue };
            if (_open && { (nearestTerrainObjects [_pos, ["TREE", "SMALL TREE"], 4, false, true]) isNotEqualTo [] }) then { continue };
            break;
        };
        _pos
    };
    private _places = [];
    private _ends = [];
    isNil {
        for "_try" from 1 to 300 do {
            private _pos = [true] call _fnc_place;
            if (_places findIf { _x distance2D _pos < RELAY_DISTANCE } == -1) then { _places pushBack _pos };
            if (count _places == RELAYS) then { break };
        };
        for "_try" from 1 to 1000 do {
            _ends = [[false] call _fnc_place, [false] call _fnc_place];
            if (abs (((_ends select 0) distance2D (_ends select 1)) - _distance) < 400) then { break };
        };
    };
    private _apart = (_ends select 0) distance2D (_ends select 1);
    ["nine places for relays, two for radios", [count _places, abs (_apart - _distance) < 400], [RELAYS, true]] call autotest_fnc_checkEqual;

    // large and medium towers in turn. Every other pair is Tuned, the second of them without the frequency of channel 1
    private _towers = _ctx get "towers";
    {
        private _large = _forEachIndex % 2 == 0;
        private _tuned = _forEachIndex % 4 > 1;
        private _off = _forEachIndex % 8 > 5;
        private _channels = [[1, 2, 3], [4, 5, 6]] select _off;
        isNil {
            private _tower = createVehicle [["acrex_relay_medium", "acrex_relay_large"] select _large, _x, [], 0, "CAN_COLLIDE"];
            _tower setPosATL _x;
            _tower setVectorUp [0, 0, 1];
            _tower setVariable ["acrex_relay_mode", ["simple", "tuned"] select _tuned];
            { _tower setVariable [format ["acrex_relay_channel%1", _forEachIndex + 1], _x] } forEach _channels;
            _tower setVariable ["autotest_radios", [1, 3] select _large];
            _towers pushBack _tower;
        };
        [format ["SEED %1: R%2 %3, %4%5, at %6, %7 m ASL", _seed, _forEachIndex, ["medium", "large"] select _large, ["Simple", "Tuned"] select _tuned, ["", " on other channels"] select _off,
            (_x select [0, 2]) apply { round _x }, round getTerrainHeightASL _x]] call autotest_fnc_log;
    } forEach _places;
    {
        private _holder = (_ctx get "holders") select _forEachIndex;
        _holder setPosATL ((_x select [0, 2]) + [EYE]);
        [format ["SEED %1: radio %2 at %3, %4 m ASL", _seed, ["A", "B"] select _forEachIndex, (_x select [0, 2]) apply { round _x }, round getTerrainHeightASL _x]] call autotest_fnc_log;
    } forEach _ends;

    private _start = diag_tickTime;
    private _racks = [{
        _this findIf { count ((_x getVariable ["acrex_relay_rackObject", objNull]) getVariable ["acrex_relay_channelsDone", []]) < (_x getVariable "autotest_radios") } == -1
    }, 300, _towers] call autotest_fnc_waitFor;
    private _rackTime = diag_tickTime - _start;
    ["every tower has its radios on their channels", _racks] call autotest_fnc_check;
    if (!_racks) exitWith {};
    private _relays = call acrex_relay_fnc_getRelays;
    ["nine relays, in the order of the log", _relays apply { _x get "object" }, _towers] call autotest_fnc_checkEqual;
    private _settled = call (_ctx get "settle");
    ["map of the relays complete", _settled select 0] call autotest_fnc_check;
    private _links = values acrex_relay_links;
    [format ["SEED %1: %2 m apart; racks after %3 s; map of the relays after another %4 s, %5 links, %6 with contact", _seed, round _apart, round _rackTime, round (_settled select 1), count _links,
        { (_x select 0) > -118 } count _links]] call autotest_fnc_log;

    private _text = format ["round %1, seed %2", _round + 1, _seed];
    [_text] call (_ctx get "sizes");
    [_text, _ctx] call (_ctx get "parts");

    private _transmit = _ctx get "transmit";
    private _compare = _ctx get "compare";
    private _f = _ctx get "f";
    private _hasContact = false;
    private _needsChain = false;
    private _shown = [];
    {
        _x params ["_name", "_tx", "_rx"];
        // at most one relay: what a chain has to beat
        1 call (_ctx get "setMax");
        call (_ctx get "forget");
        ([_f, _tx, _rx, 10] call _transmit) params ["_singleHeard", "_singleGaps", "_single", "_singleWay"];

        // a chain over three at most, for 30 s, with nothing stored but the map of the relays
        3 call (_ctx get "setMax");
        call (_ctx get "settle");
        // without contact the relay addon and ACRE2 also ask for hopeless paths, which can take seconds: not this one's time
        private _left = call (_ctx get "queue");
        [format ["SEED %1 %2: ACRE2 worked on the requests of the transmission before for another %3 ms, its contact: %4", _seed, _name, _left, _singleHeard >= 0]] call autotest_fnc_log;
        [_name + ": ACRE2's queue empties within 2 minutes", _left >= 0, _left] call autotest_fnc_check;
        call (_ctx get "forget");
        ([_f, _tx, _rx, 30] call _transmit) params ["_heard", "_gaps", "_quality", "_way", "_text"];
        [format ["SEED %1 %2: heard after %3 ms, %4 gaps, quality %5 over %6 (one relay at most: %7 over %8) | %9", _seed, _name, _heard, _gaps, _quality toFixed 3, _way, _single toFixed 3, _singleWay, _text]] call autotest_fnc_log;
        [_name + ": no gap once there is contact", [_singleGaps, _gaps], [0, 0]] call autotest_fnc_checkEqual;
        if (_heard >= 0) then { [_name + ": contact within 1.5 s", _heard < 1500, _heard] call autotest_fnc_check };
        [_name + ": not worse than with one relay at most", _quality >= _single - TOLERANCE, [_quality, _single]] call autotest_fnc_check;
        _hasContact = _hasContact || { _quality > 0 };
        _needsChain = _needsChain || { _quality > 0 && { _single <= 0 } };

        8 call (_ctx get "setMax");
        call (_ctx get "settle");
        [format ["SEED %1 %2, limit 8", _seed, _name], _ctx, _tx, _rx] call _compare;
        3 call (_ctx get "setMax");
        call (_ctx get "settle");
        _shown = [format ["SEED %1 %2, limit 3", _seed, _name], _ctx, _tx, _rx] call _compare;
    } forEach [["B to A", _b, _a], ["A to B", _a, _b]];
    [format ["SEED %1: contact %2, only over several relays %3", _seed, _hasContact, _needsChain]] call autotest_fnc_log;
    [_text + " after its transmissions"] call (_ctx get "sizes");
    (_ctx get "results") pushBack [_seed, round _apart, _hasContact, _needsChain];
    [format ["seed%1_route", _round + 1]] call (_ctx get "showMap");

    // the first relay of the route leaves it: Tuned, its radios on other channels
    if (_shown isNotEqualTo []) then {
        private _name = _shown select 0;
        private _relay = _relays select parseNumber (_name select [1]);
        [_relay get "object", [["mode", "tuned"]]] call acrex_relay_fnc_updateRelay;
        { [_x, 7 + _forEachIndex] call acre_api_fnc_setRadioChannel } forEach ([_relay] call acrex_relay_fnc_getRelayRadios);
        uiSleep 1;
        call (_ctx get "settle");
        private _without = [format ["SEED %1 A to B, %2 Tuned to other channels", _seed, _name], _ctx, _a, _b] call _compare;
        [_name + " isn't in the route any more", _name in _without, false] call autotest_fnc_checkEqual;
        [format ["seed%1_without_%2", _round + 1, _name]] call (_ctx get "showMap");
    };
    if (_round < 2) then { [format ["seed%1_tower", _seed], _towers select 0] call (_ctx get "showTower") };
};

private _tests = [
    ["Setup: two radios", {
        params ["_ctx"];
        private _ready = [{ ACRE_DATA_SYNCED && { !isNil "ACRE_SERVER_INIT" } && { ACRE_MAP_LOADED } }, 120] call autotest_fnc_waitFor;
        ["ACRE data synced, map loaded", _ready] call autotest_fnc_check;
        _ctx set ["model", acre_sys_signal_signalModel];
        _ctx set ["maxRelays", acrex_relay_set_maxRelays];
        _ctx set ["trackRelayUse", acrex_relay_trackRelayUse];
        acre_sys_signal_signalModel = MULTIPATH;
        acrex_relay_trackRelayUse = true;
        _ctx set ["towers", []];
        _ctx set ["holders", []];
        _ctx set ["results", []];
        _ctx set ["compared", []];
        player allowDamage false;
        if (backpack player isEqualTo "") then { player addBackpack "B_AssaultPack_rgr" };

        _ctx set ["setMax", {
            ["acrex_relay_set_maxRelays", _this, 0, "server"] call CBA_settings_fnc_set;
            [{ round acrex_relay_set_maxRelays == _this }, 5, _this] call autotest_fnc_waitFor
        }];
        _ctx set ["clear", { // the context
            private _towers = _this get "towers";
            { [_x, true] call acrex_relay_fnc_removeRelay; deleteVehicle _x } forEach _towers;
            _towers resize 0;
            [{ (call acrex_relay_fnc_getRelays) isEqualTo [] }, 10] call autotest_fnc_waitFor
        }];
        // what could grow during a mission: the relay addon's stores, the terminals with the racks, ACRE2's radios
        _ctx set ["sizes", {
            params ["_text"];
            private _stores = ["legs", "links", "linkFrequencies", "linkPlaces", "linkMoving", "linkQuality", "linkQueue", "linkOpen", "linkRejected", "chains", "directQuality", "relayInUse", "noContact",
                "antennaCache", "radioCache", "frequencyCache", "radioRange", "sensitivity", "lastRelayUse", "lastSignal"];
            [format ["SIZES %1: %2 relays, %3 terminals, %4 racks and radios known to ACRE2, %5 CBA per frame handlers, %6 fps; stores %7", _text, count (call acrex_relay_fnc_getRelays),
                count allMissionObjects "acrex_relay_terminal", count allVariables acre_sys_data_radioData, count CBA_common_perFrameHandlerArray, round diag_fps,
                _stores apply { format ["%1 %2", _x, count (missionNamespace getVariable ["acrex_relay_" + _x, []])] }]] call autotest_fnc_log;
        }];
        // ms per call of the parts of a transmission's calculation, with the relays of this seed
        _ctx set ["parts", {
            params ["_text", "_ctx"];
            private _relays = call acrex_relay_fnc_getRelays;
            (_ctx get "radios") params ["_a", "_b"];
            private _f = _ctx get "f";
            private _relay = _relays select 0;
            private _radio = ([_relay] call acrex_relay_fnc_getRelayRadios) select 0;
            private _rackObject = _relay get "rackObject";
            private _parts = [];
            {
                _x params ["_name", "_code"];
                private _ms = 0;
                isNil {
                    private _start = diag_tickTime;
                    for "_i" from 1 to 300 do { call _code };
                    _ms = 1000 * (diag_tickTime - _start) / 300;
                };
                _parts pushBack format ["%1 %2", _name, _ms toFixed 3];
            } forEach [
                ["empty loop", { }],
                ["getRelays", { call acrex_relay_fnc_getRelays }],
                ["getForwardRadio of all relays", { { [_x, _f, _b, _a] call acrex_relay_fnc_getForwardRadio } forEach _relays }],
                ["getRelayAntenna of all relays", { { [_x] call acrex_relay_fnc_getRelayAntenna } forEach _relays }],
                ["ACRE2 findAntenna", { [_a] call acre_sys_components_fnc_findAntenna }],
                ["ACRE2 racks of a terminal", { [_rackObject] call acre_sys_rack_fnc_getVehicleRacks }],
                ["ACRE2 channel data", { [_radio, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent }],
                ["ACRE2 on/off state", { [_radio, "getOnOffState"] call acre_sys_data_fnc_dataEvent }]
            ];
            [format ["PARTS %1 [ms per call]: %2", _text, _parts joinString ", "]] call autotest_fnc_log;
        }];
        // ACRE2's own calculation inside the calls, timed from here
        autotest_acreMs = 0;
        _ctx set ["acreFunc", acrex_relay_acreSignalFunc];
        autotest_acreFunc = acrex_relay_acreSignalFunc;
        if (acrex_relay_directSignalFunc isEqualTo acrex_relay_acreSignalFunc) then {
            acrex_relay_acreSignalFunc = { private _from = diag_tickTime; private _answer = _this call autotest_acreFunc; autotest_acreMs = autotest_acreMs + 1000 * (diag_tickTime - _from); _answer };
            acrex_relay_directSignalFunc = acrex_relay_acreSignalFunc;
            _ctx set ["wrapped", true];
        };
        _ctx set ["forget", {
            isNil { { _x call { { _this deleteAt _x } forEach (keys _this) } } forEach [acrex_relay_legs, acrex_relay_directQuality, acrex_relay_relayInUse, acrex_relay_noContact, acrex_relay_chains] };
        }];
        // the map of the relays has looked at every change and has all its answers: [done, seconds]
        _ctx set ["settle", {
            private _start = diag_tickTime;
            uiSleep 1.3;
            private _done = [{ acrex_relay_linkQueue isEqualTo [] && { acrex_relay_linkOpen isEqualTo [] } }, 300] call autotest_fnc_waitFor;
            [_done, diag_tickTime - _start]
        }];
        // asks like ACRE2: its loop runs every 0.06 s and asks 0.2 s after an answer, or at once while it's -992.
        // [ms until heard, rounds without a signal after that, quality at the end, relays at the end as names, text with the times]
        _ctx set ["transmit", {
            params ["_f", "_tx", "_rx", "_seconds"];
            isNil {
                missionNamespace setVariable [_tx + "_running_count", 0];
                missionNamespace setVariable [_tx + "_best_signal", -992];
                missionNamespace setVariable [_tx + "_best_px", 0];
                missionNamespace setVariable [_tx + "_best_ant", ""];
                autotest_load = createHashMapFromArray [["start", diag_tickTime], ["loop", 0], ["next", 0], ["heard", -1], ["gaps", 0], ["last", []], ["ways", []], ["times", []], ["waiting", []], ["waited", 0], ["waitingSince", -1], ["frame", 0]];
            };
            private _pfh = [{
                params ["_args"];
                private _now = diag_tickTime;
                autotest_load set ["frame", (autotest_load get "frame") max (1000 * diag_deltaTime)];
                if (_now < (autotest_load get "loop")) exitWith {};
                autotest_load set ["loop", _now + 0.06];
                if (_now < (autotest_load get "next")) exitWith {};
                private _result = _args call acrex_relay_fnc_getSignal;
                private _ms = 1000 * (diag_tickTime - _now);
                (autotest_load get "times") pushBack _ms;
                // the calls without an answer yet: ACRE2 asks again in its next loop
                private _since = autotest_load get "waitingSince";
                if (_since >= 0) then { autotest_load set ["waited", (autotest_load get "waited") + _now - _since] };
                private _waits = (_result select 1) isEqualTo -992;
                if (_waits) then { (autotest_load get "waiting") pushBack _ms };
                autotest_load set ["waitingSince", [-1, _now] select _waits];
                autotest_load set ["next", [_now + 0.2, 0] select _waits];
                autotest_load set ["last", _result];
                private _way = acrex_relay_lastRelayUse getOrDefault [(_args select 3) + ">" + (_args select 2), ""];
                private _ways = autotest_load get "ways";
                if (_ways isEqualTo [] || { (_ways select -1 select 1) isNotEqualTo _way }) then { _ways pushBack [round (1000 * (_now - (autotest_load get "start"))), _way, _result select 0] };
                if ((_result select 0) > 0) then {
                    if ((autotest_load get "heard") < 0) then { autotest_load set ["heard", _now - (autotest_load get "start")] };
                } else {
                    if ((autotest_load get "heard") >= 0) then { autotest_load set ["gaps", (autotest_load get "gaps") + 1] };
                };
            }, 0, [_f, POWER, _rx, _tx]] call CBA_fnc_addPerFrameHandler;
            autotest_acreMs = 0;
            uiSleep _seconds;
            private _acreMs = autotest_acreMs;
            [_pfh] call CBA_fnc_removePerFrameHandler;

            private _times = autotest_load get "times";
            _times sort true;
            private _sum = 0;
            { _sum = _sum + _x } forEach _times;
            private _waiting = autotest_load get "waiting";
            private _waited = autotest_load get "waited";
            private _waitingText = if (_waiting isEqualTo []) then { "none" } else {
                format ["%1 calls in %2 ms (%3 per second), longest %4 ms", count _waiting, round (1000 * _waited), (count _waiting / (_waited max 0.001)) toFixed 1, (selectMax _waiting) toFixed 2]
            };
            private _ids = (call acrex_relay_fnc_getRelays) apply { _x get "id" };
            private _ways = (autotest_load get "ways") apply {
                private _way = _x select 1;
                if !(_way isEqualType []) then { _way = [_way] - [""] };
                [_x select 0, _way apply { format ["R%1", _ids find _x] }, (_x select 2) toFixed 3]
            };
            private _heard = autotest_load get "heard";
            [
                [-1, round (1000 * _heard)] select (_heard >= 0),
                autotest_load get "gaps",
                (autotest_load get "last") param [0, 0],
                _ways select -1 select 1,
                format ["%1 calls: average %2 ms, 95 percent %3 ms, worst %4 ms, %5 ms per second, of these %9 in ACRE2's direct signal; waiting for the first answers: %6; longest frame %7 ms; routes [ms, relays, quality] %8", count _times, (_sum / count _times) toFixed 2,
                    (_times select floor (0.95 * (count _times - 1))) toFixed 2, (_times select -1) toFixed 2, (_sum / _seconds) toFixed 1, _waitingText, round (autotest_load get "frame"), _ways, (_acreMs / _seconds) toFixed 1]
            ]
        }];
        // ms until ACRE2's extension, which works on one request after the other, answers a quick one; -1: not within 2 minutes
        _ctx set ["queue", {
            autotest_probe = -1;
            private _asked = diag_tickTime;
            isNil {
                ["process_signal", [1, "autotest_probe", [1000, 1000, 400], [0, 1, 0], "ACRE_643CM_VHF_TNC", [1100, 1000, 400], [0, 1, 0], "ACRE_643CM_VHF_TNC", 60, POWER,
                    acre_sys_signal_terrainScaling, diag_tickTime, 0, acre_sys_signal_omnidirectionalRadios], 2, { autotest_probe = diag_tickTime }, []] call acre_sys_core_fnc_callExt;
            };
            private _empty = [{ autotest_probe > 0 }, 120] call autotest_fnc_waitFor;
            [-1, round (1000 * (autotest_probe - _asked))] select _empty
        }];
        // a transmission and the coverage map, from the same place to the same place: the relays the coverage map shows
        _ctx set ["compare", {
            params ["_name", "_ctx", "_tx", "_rx"];
            ([_ctx get "f", _tx, _rx, 10] call (_ctx get "transmit")) params ["", "", "_quality", "_way"];
            private _fnc_ground = { (((([_this] call acrex_relay_fnc_getAntennas) select 0) select 2)) vectorAdd [0, 0, -EYE] };
            acrex_debug_txPos = _tx call _fnc_ground;
            acrex_debug_rxPos = _rx call _fnc_ground;
            // what the transmission left in ACRE2's queue isn't the coverage map's
            call (_ctx get "queue");
            private _start = diag_tickTime;
            [] call acrex_debug_fnc_coveragePaths;
            private _seconds = diag_tickTime - _start;
            hintSilent "";
            private _used = (acrex_debug_paths select { _x select 5 }) param [0, [-1, [], [], [], 0]];
            private _unknown = { (_x select 0) == -1 } count acrex_debug_paths;
            private _skipped = { (_x select 0) == -2 } count acrex_debug_paths;
            private _direct = (acrex_debug_paths select { (_x select 4) == 0 }) select 0 select 0;

            // ends that LOS Simple finds no contact for: [transmitter, relay or receiver at the other end, the radio that listens]
            private _relays = call acrex_relay_fnc_getRelays;
            private _f = _ctx get "f";
            private _fnc_rejected = {
                params ["_from", "_to", "_radio"];
                private _dBm = (acrex_relay_legs getOrDefault [format ["acrex_relay_estimate_%1_%2", _from, _to], []]) param [0, -992];
                _estimates pushBack _dBm;
                _dBm != -992 && { ([_dBm, _radio] call acrex_relay_fnc_dbmToPx) <= 0 }
            };
            private _allEstimates = [];
            private _rejected = acrex_debug_paths apply {
                private _estimates = [];
                _allEstimates pushBack _estimates;
                private _hops = (_x select 1) apply { _relays select parseNumber (_x select [1]) };
                if (_hops isEqualTo []) then { [_tx, _rx, _rx] call _fnc_rejected } else {
                    ([_tx, (_hops select 0) get "id", [_hops select 0, _f, _rx, _tx] call acrex_relay_fnc_getForwardRadio] call _fnc_rejected)
                    || { [(_hops select -1) get "id", _rx, _rx] call _fnc_rejected }
                }
            };
            private _usedEstimates = _allEstimates param [acrex_debug_paths find _used, []];
            private _usedRejected = _rejected param [acrex_debug_paths find _used, false];
            private _singles = [0];
            { if (!(_rejected select _forEachIndex) && { (_x select 4) < 2 }) then { _singles pushBack (_x select 0) } } forEach acrex_debug_paths;
            private _single = selectMax _singles;
            private _best = selectMax ((acrex_debug_paths select { (_x select 4) < 2 }) apply { _x select 0 });
            private _same = (_used select 1) isEqualTo _way;
            // routes over as many relays are equally good when they share the weakest leg
            private _tie = !_same && { count _way == (_used select 4) && { abs ((_used select 0) - _quality) < 0.001 } };
            // the transmission tries a relay LOS Simple rejects when nothing else has contact, the coverage map doesn't
            private _mapQuality = (_used select 0) max 0;
            private _tried = _mapQuality <= 0 && { _quality > 0 && { (acrex_debug_paths findIf { (_x select 0) == -2 && { (_x select 1) isEqualTo _way } }) != -1 } };
            if (_tried) then { [format ["%1: NOT CALCULATED on the coverage map, the transmission has contact over %2 (%3)", _name, _way, _quality toFixed 3]] call autotest_fnc_log };

            // ACRE2's queue is empty again: a quick request gets its answer at once, and so does the next transmission
            private _queue = call (_ctx get "queue");
            [_name + ": ACRE2's queue is empty after the coverage map [ms]", _queue >= 0 && { _queue < 500 }, _queue] call autotest_fnc_check;
            if (_quality > 0) then {
                ([_f, _tx, _rx, 5] call (_ctx get "transmit")) params ["_again"];
                [_name + ": a transmission right after the coverage map has contact within 1.5 s [ms]", _again >= 0 && { _again < 1500 }, _again] call autotest_fnc_check;
            };
            [format ["%1: transmission %2 over %3, coverage map %4 over %5, its legs %6, direct %7, best with one relay at most %8 (%13 without those that LOS Simple rejects), %9 of %10 connections unknown, %14 not calculated, %11 s%12", _name, _quality toFixed 3, _way,
                (_used select 0) toFixed 3, _used select 1, (_used select 2) apply { _x toFixed 3 }, _direct toFixed 3, _best toFixed 3, _unknown, count acrex_debug_paths, _seconds toFixed 1,
                ["", " - another route, equally good"] select _tie, _single toFixed 3, _skipped]] call autotest_fnc_log;
            private _known = _usedRejected && { (_used select 0) > _quality };
            (_ctx get "compared") pushBack [_name, _known, _quality, _used select 0, _tried];
            if (_known) then {
                [format ["%1: LOS SIMPLE REJECTS the best route %2 (%3), the transmission doesn't use it and gets %4; LOS Simple at its ends %5 dBm, the receiving radio needs more than %6 dBm", _name, _used select 1, (_used select 0) toFixed 3, _quality toFixed 3,
                    _usedEstimates, ([_rx] call acrex_relay_fnc_getSensitivity) select 0]] call autotest_fnc_log;
            };
            [_name + ": the coverage map got every answer", _unknown, 0] call autotest_fnc_checkEqual;
            if (!_known && { !_tried }) then {
                [_name + ": the same route, or an equally good one", _same || { _tie }, [_way, _used select 1]] call autotest_fnc_check;
                [_name + ": the same quality", abs (_mapQuality - _quality) < TOLERANCE, [_quality, _used select 0]] call autotest_fnc_check;
            };
            [_name + ": not worse than the direct signal and the best single relay it asks for", _quality >= _single - TOLERANCE, [_quality, _single]] call autotest_fnc_check;
            _used select 1
        }];

        // pictures for a person to look at, only when shots.txt is there: a script outside captures the screen at each "[shot]" line
        _ctx set ["showMap", {
            params ["_name"];
            if !(fileExists "shots.txt") exitWith {};
            private _points = [acrex_debug_txPos, acrex_debug_rxPos] + ((call acrex_relay_fnc_getRelays) apply { getPosASL (_x get "object") });
            private _xs = _points apply { _x select 0 };
            private _ys = _points apply { _x select 1 };
            openMap true;
            uiSleep 1;
            mapAnimAdd [0, 1 min (1.1 * ((selectMax _xs - selectMin _xs) max (selectMax _ys - selectMin _ys)) / worldSize), [(selectMax _xs + selectMin _xs) / 2, (selectMax _ys + selectMin _ys) / 2]];
            mapAnimCommit;
            uiSleep 2;
            diag_log text format ["[shot]%1", _name];
            uiSleep 4;
            openMap false;
        }];
        _ctx set ["showTower", {
            params ["_name", "_tower"];
            if !(fileExists "shots.txt") exitWith {};
            private _camera = "camera" camCreate (_tower modelToWorld [0, 0, 0]);
            _camera cameraEffect ["internal", "back"];
            showCinemaBorder false;
            private _pos = getPosASL _tower;
            private _at = _pos vectorAdd [45, -55, 0];
            _at set [2, ((_pos select 2) max getTerrainHeightASL _at) + 22];
            _camera setPosASL _at;
            _camera camSetTarget (ASLToAGL (_pos vectorAdd [0, 0, 18]));
            _camera camCommit 0;
            uiSleep 5;
            diag_log text format ["[shot]%1", _name];
            uiSleep 3;
            _camera cameraEffect ["terminate", "back"];
            camDestroy _camera;
        }];

        private _before = [] call acre_api_fnc_getCurrentRadioList;
        for "_i" from 1 to 2 do { player addItemToBackpack "ACRE_PRC152" };
        private _fnc_new = { (([] call acre_api_fnc_getCurrentRadioList) - _this) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" } };
        [{ count ((_this select 0) call (_this select 1)) >= 2 }, 30, [_before, _fnc_new]] call autotest_fnc_waitFor;
        private _radios = _before call _fnc_new;
        ["two PRC-152 with IDs", count _radios, 2] call autotest_fnc_checkEqual;
        if (count _radios < 2) exitWith {};
        {
            private _radio = _x;
            private _pos = (getPosATL player) vectorAdd [5 + 3 * _forEachIndex, 0, EYE];
            private _holder = objNull;
            isNil {
                _holder = createVehicle ["GroundWeaponHolder", _pos, [], 0, "CAN_COLLIDE"];
                _holder setPosATL _pos;
                _holder addItemCargoGlobal [_radio, 1];
                player removeItem _radio;
            };
            (_ctx get "holders") pushBack _holder;
            private _moved = [{ private _o = [_this select 0] call acre_sys_radio_fnc_getRadioObject; !isNil "_o" && { _o isEqualTo (_this select 1) } }, 20, [_radio, _holder]] call autotest_fnc_waitFor;
            [format ["%1 on the ground", _radio], _moved] call autotest_fnc_check;
        } forEach _radios;
        _ctx set ["f", ([_radios select 0, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "frequencyTX"];

        if (isNil "acrex_debug_initDone") then { [objNull] call acrex_debug_fnc_coverageInit };
        acrex_debug_radioIndex = 2;
        acrex_debug_power = POWER;
        acrex_debug_height = EYE;
        ["the coverage map's radio: the same frequency", acrex_debug_radios select 2 select 4, _ctx get "f"] call autotest_fnc_checkEqual;
        _ctx set ["radios", _radios];
    }, 180]
];
{
    _x params ["_seed", "_distance"];
    _tests pushBack [format ["Seed %1%3: nine relays at random places, the radios %2 km apart", _seed, _distance / 1000, ["", " once more"] select (_forEachIndex == 4)], _fnc_seed, 900];
} forEach SEEDS;
_tests pushBack ["Cleanup", {
    params ["_ctx"];
    if !("clear" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
    [format ["ALL SEEDS [seed, metres between the radios, contact, only over several relays]: %1", _ctx get "results"]] call autotest_fnc_log;
    private _compared = _ctx get "compared";
    [format ["ALL SEEDS: %1 comparisons with the coverage map, in %2 of them LOS Simple rejects the best route [name, -, quality of the transmission, of the best route]: %3", count _compared, { _x select 1 } count _compared, _compared select { _x select 1 }]] call autotest_fnc_log;
    [format ["ALL SEEDS: in %1 of them the transmission has contact over a route the coverage map shows as not calculated [name, quality]: %2", { _x select 4 } count _compared, (_compared select { _x select 4 }) apply { [_x select 0, _x select 2] }]] call autotest_fnc_log;
    ["no relays left", _ctx call (_ctx get "clear")] call autotest_fnc_check;
    { deleteVehicle _x } forEach (_ctx get "holders");
    if ("wrapped" in _ctx) then { acrex_relay_acreSignalFunc = autotest_acreFunc; acrex_relay_directSignalFunc = autotest_acreFunc };
    (_ctx get "maxRelays") call (_ctx get "setMax");
    acre_sys_signal_signalModel = _ctx get "model";
    acrex_relay_trackRelayUse = _ctx get "trackRelayUse";
    [] call acrex_debug_fnc_coverageClear;
}];
_tests
