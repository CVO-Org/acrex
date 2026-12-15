/*
* Author: Zorn
* Suite: relays late in a mission, on real terrain. ACRE2's multipath model gets slower with every change of the
* transmitter's position, on paths without reflections: the contact over a relay must still come quickly.
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* [["relaySlow"]] spawn autotest_fnc_runAll;
*
* Public: No
*/

#define MULTIPATH 2
#define CHANGES 400

[
    ["Setup: two speakers and a receiver behind hills, eight relays", {
        params ["_ctx"];
        private _ready = [{ ACRE_DATA_SYNCED && { !isNil "ACRE_SERVER_INIT" } && { ACRE_MAP_LOADED } }, 120] call autotest_fnc_waitFor;
        ["ACRE data synced, map loaded", _ready] call autotest_fnc_check;
        _ctx set ["model", acre_sys_signal_signalModel];
        acre_sys_signal_signalModel = MULTIPATH;
        // one relay per transmission, except in the test of the relay chains
        _ctx set ["maxRelays", acrex_relay_set_maxRelays];
        ["acrex_relay_set_maxRelays", 1, 0, "server"] call CBA_settings_fnc_set;
        [format ["signal model LOS Multipath (the profile has %1)", _ctx get "model"]] call autotest_fnc_log;
        player allowDamage false;
        player setPosATL [14640, 16760, 0];
        if (backpack player isEqualTo "") then { player addBackpack "B_AssaultPack_rgr" };

        private _before = [] call acre_api_fnc_getCurrentRadioList;
        for "_i" from 1 to 3 do { player addItemToBackpack "ACRE_PRC152" };
        private _fnc_new = { (([] call acre_api_fnc_getCurrentRadioList) - _this) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" } };
        _ctx set ["hasRadios", [{ count ((_this select 0) call (_this select 1)) >= 3 }, 30, [_before, _fnc_new]] call autotest_fnc_waitFor];
        private _radios = _before call _fnc_new;
        ["three PRC-152 with IDs", count _radios, 3] call autotest_fnc_checkEqual;
        if (count _radios < 3) exitWith {};
        _ctx set ["radios", _radios];

        private _objects = [];
        _ctx set ["objects", _objects];
        {
            _x params ["_radio", "_pos"];
            private _holder = objNull;
            isNil {
                _holder = createVehicle ["GroundWeaponHolder", _pos, [], 0, "CAN_COLLIDE"];
                _holder setPosATL _pos;     // as high as a radio on a soldier's back
                _holder addItemCargoGlobal [_radio, 1];
                player removeItem _radio;
            };
            _objects pushBack _holder;
            private _moved = [{ private _o = [_this select 0] call acre_sys_radio_fnc_getRadioObject; !isNil "_o" && { _o isEqualTo (_this select 1) } }, 20, [_radio, _holder]] call autotest_fnc_waitFor;
            [format ["%1 on the ground", _radio], _moved] call autotest_fnc_check;
        } forEach [[_radios select 0, [19450, 17250, 1.5]], [_radios select 1, [19470, 17250, 1.5]], [_radios select 2, [20744.1, 7420.37, 1.5]]];

        // seven relays near the speakers that can't reach the receiver; the useful one, on a ridge, is the last in the list
        private _places = [0, 50, 100, 150, 200, 250, 300] apply { [19450 + 800 * sin _x, 17250 + 800 * cos _x, 0] };
        _places pushBack [19347.1, 9585.19, 0];
        {
            private _mast = createVehicle ["Land_TTowerSmall_1_F", _x, [], 0, "CAN_COLLIDE"];
            _objects pushBack _mast;
            [_mast, [["height", [6, 30] select (_forEachIndex == 7)], ["power", 5000]]] call acrex_relay_fnc_addRelay;
        } forEach _places;
        ["eight relays", count (call acrex_relay_fnc_getRelays), 8] call autotest_fnc_checkEqual;

        _ctx set ["f", ([_radios select 0, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "frequencyTX"];
        _ctx set ["tx", ([_radios select 0] call acre_sys_components_fnc_findAntenna) select 0];
        _ctx set ["rx", ([_radios select 2] call acre_sys_components_fnc_findAntenna) select 0];

        // [from (positions in turn), to, antennas, count]: [ms per request, last dBm]
        _ctx set ["time", {
            params ["_from", "_to", "_antennas", "_count"];
            autotest_loadAnswers = []; autotest_loadDbm = -992;
            private _start = 0;
            isNil {
                _start = diag_tickTime;
                for "_i" from 1 to _count do {
                    ["process_signal", [MULTIPATH, format ["load_%1", _i], _from select (_i % count _from), [0, 1, 0], _antennas select 0, _to, [0, 1, 0], _antennas select 1,
                        60, 5000, acre_sys_signal_terrainScaling, _start, 0, acre_sys_signal_omnidirectionalRadios], 2, {
                            params ["", "_result"];
                            autotest_loadAnswers pushBack diag_tickTime;
                            autotest_loadDbm = _result param [1, -992];
                        }, []] call acre_sys_core_fnc_callExt;
                };
            };
            private _done = [{ count autotest_loadAnswers >= _this }, 120, _count] call autotest_fnc_waitFor;
            [if (_done) then { 1000 * ((selectMax autotest_loadAnswers) - _start) / _count } else { -1 }, autotest_loadDbm]
        }];

        // asks like ACRE2 (sys_core fnc_processRadioSpeaker): every 0.2 s, every frame while the result is -992.
        // [speaker, receiver, seconds]: [ms until heard, rounds without a signal after that, relay, longest relay request in ms]
        _ctx set ["transmit", {
            params ["_f", "_tx", "_rx", "_seconds"];
            isNil {
                missionNamespace setVariable [_tx + "_running_count", 0];
                missionNamespace setVariable [_tx + "_best_signal", -992];
                missionNamespace setVariable [_tx + "_best_px", 0];
                missionNamespace setVariable [_tx + "_best_ant", ""];
                autotest_load = createHashMapFromArray [["start", diag_tickTime], ["next", 0], ["heard", -1], ["gaps", 0]];
            };
            private _pfh = [{
                params ["_args"];
                private _now = diag_tickTime;
                if (_now < (autotest_load get "next")) exitWith {};
                private _result = _args call acrex_relay_fnc_getSignal;
                autotest_load set ["next", [_now + 0.2, 0] select ((_result select 1) isEqualTo -992)];
                if ((_result select 0) > 0) then {
                    if ((autotest_load get "heard") < 0) then { autotest_load set ["heard", _now - (autotest_load get "start")] };
                } else {
                    if ((autotest_load get "heard") >= 0) then { autotest_load set ["gaps", (autotest_load get "gaps") + 1] };
                };
            }, 0, [_f, 5000, _rx, _tx]] call CBA_fnc_addPerFrameHandler;
            private _until = diag_tickTime + _seconds;
            [{ diag_tickTime > _this || { (autotest_load get "heard") >= 0 } }, _seconds + 5, _until] call autotest_fnc_waitFor;
            uiSleep 5;
            [_pfh] call CBA_fnc_removePerFrameHandler;
            [round (1000 * (autotest_load get "heard")), autotest_load get "gaps", acrex_relay_lastRelayUse getOrDefault [_tx + ">" + _rx, ""]]
        }];
        // nothing of ours and no direct request in ACRE2's queue
        _ctx set ["idle", {
            [{ (values acrex_relay_legs) findIf { _x select 2 } == -1 && { _this findIf { (missionNamespace getVariable [_x + "_running_count", 0]) > 0 } == -1 } }, 120, _this] call autotest_fnc_waitFor
        }];
        acrex_relay_trackRelayUse = true;
    }, 180],

    ["Early in the mission: heard over the useful relay", {
        params ["_ctx"];
        if !("idle" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "", "_rx"];
        private _result = [_ctx get "f", _tx, _rx, 30] call (_ctx get "transmit");
        [format ["EARLY [ms until heard, gaps, relay] %1", _result]] call autotest_fnc_log;
        ["heard within 1 s", (_result select 0) >= 0 && { (_result select 0) < 1000 }, _result select 0] call autotest_fnc_check;
        ["no gap after that", _result select 1, 0] call autotest_fnc_checkEqual;
        ["queue empty again", (_ctx get "radios") call (_ctx get "idle")] call autotest_fnc_check;
    }, 180],

    ["After many transmitter changes: dead paths are slow", {
        params ["_ctx"];
        if !("idle" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        private _a = (_ctx get "tx") select 2;
        private _b = (_ctx get "rx") select 2;
        private _radio = (_ctx get "tx") select 0;
        private _relayAntenna = "ACRE_643CM_VHF_TNC";
        private _time = _ctx get "time";

        // a relay's leg to the receiver without any contact
        private _deadRelay = ((call acrex_relay_fnc_getRelays) apply { [_x] call acrex_relay_fnc_getRelayAntenna }) select [0, 7];
        {
            [format ["LEG %1 -> receiver before: [ms, dBm] %2", _forEachIndex, [[_x select 0], _b, [_relayAntenna, _radio], 2] call _time]] call autotest_fnc_log;
        } forEach _deadRelay;
        [format ["DIRECT before: [ms, dBm] %1", [[_a], _b, [_radio, _radio], 2] call _time]] call autotest_fnc_log;

        // two points 1 m apart, to a receiver high up that is quick to calculate
        private _high = [19450, 21250, 500];
        private _changes = [[_a, _a vectorAdd [1, 0, 0]], _high, [_radio, _radio], CHANGES] call _time;
        [format ["%1 changes: %2 ms each", CHANGES, _changes select 0]] call autotest_fnc_log;
        {
            [format ["LEG %1 -> receiver after: [ms, dBm] %2", _forEachIndex, [[_x select 0], _b, [_relayAntenna, _radio], 1] call _time]] call autotest_fnc_log;
        } forEach _deadRelay;
        private _direct = [[_a], _b, [_radio, _radio], 1] call _time;
        [format ["DIRECT after: [ms, dBm] %1", _direct]] call autotest_fnc_log;
        ["direct path dead", (_direct select 1) < -118, _direct] call autotest_fnc_check;
    }, 300],

    ["Late in the mission: known speaker, then a new one", {
        params ["_ctx"];
        if !("idle" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_new", "_rx"];

        private _known = [_ctx get "f", _tx, _rx, 60] call (_ctx get "transmit");
        [format ["LATE, known speaker: [ms until heard, gaps, relay] %1", _known]] call autotest_fnc_log;
        ["known speaker: heard within 1 s", (_known select 0) >= 0 && { (_known select 0) < 1000 }, _known select 0] call autotest_fnc_check;
        ["known speaker: no gap", _known select 1, 0] call autotest_fnc_checkEqual;

        // nothing stored, as for a speaker this client hears for the first time
        ["queue empty again", (_ctx get "radios") call (_ctx get "idle")] call autotest_fnc_check;
        { _x call { { _this deleteAt _x } forEach (keys _this) } } forEach [acrex_relay_legs, acrex_relay_directQuality, acrex_relay_relayInUse, acrex_relay_noContact];
        private _first = [_ctx get "f", _new, _rx, 60] call (_ctx get "transmit");
        [format ["LATE, new speaker, nothing stored: [ms until heard, gaps, relay] %1", _first]] call autotest_fnc_log;
        ["new speaker: heard within 1 s", (_first select 0) >= 0 && { (_first select 0) < 1000 }, _first select 0] call autotest_fnc_check;
        ["new speaker: no gap", _first select 1, 0] call autotest_fnc_checkEqual;
        private _open = { _x select 2 } count (values acrex_relay_legs);
        ["no slow request left behind in the queue", _open + (missionNamespace getVariable [_new + "_running_count", 0]), 0] call autotest_fnc_checkEqual;
    }, 420],

    ["Late in the mission, relay chains on: the map of the relays doesn't hold up a call", {
        params ["_ctx"];
        if !("idle" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_new", "_rx"];
        ["queue empty", (_ctx get "radios") call (_ctx get "idle")] call autotest_fnc_check;
        { _x call { { _this deleteAt _x } forEach (keys _this) } } forEach [acrex_relay_legs, acrex_relay_directQuality, acrex_relay_relayInUse, acrex_relay_noContact, acrex_relay_chains];
        private _before = acrex_relay_linkRequests;
        ["acrex_relay_set_maxRelays", 3, 0, "server"] call CBA_settings_fnc_set;
        [{ acrex_relay_set_maxRelays == 3 }, 5] call autotest_fnc_waitFor;

        // the first call starts the map
        private _start = diag_tickTime;
        private _first = [_ctx get "f", _new, _rx, 60] call (_ctx get "transmit");
        [format ["CHAINS, nothing stored and no map: [ms until heard, gaps, relays] %1", _first]] call autotest_fnc_log;
        ["first call: heard within 1.5 s", (_first select 0) >= 0 && { (_first select 0) < 1500 }, _first select 0] call autotest_fnc_check;
        ["first call: no gap", _first select 1, 0] call autotest_fnc_checkEqual;

        private _done = [{ acrex_relay_linkQueue isEqualTo [] && { acrex_relay_linkOpen isEqualTo [] } }, 240] call autotest_fnc_waitFor;
        private _values = values acrex_relay_links;
        [format ["CHAINS map of 8 relays, %1 frequencies: done %2 after %3 s, %4 requests, %5 links, %6 rejected by LOS Simple and not measured, seconds of the last slow rejected request %7",
            count acrex_relay_linkFrequencies, _done, round (diag_tickTime - _start), acrex_relay_linkRequests - _before, count _values, { _x param [2, false] } count _values, acrex_relay_rejected select 2]] call autotest_fnc_log;
        ["map complete", _done] call autotest_fnc_check;

        private _second = [_ctx get "f", _tx, _rx, 60] call (_ctx get "transmit");
        [format ["CHAINS, with the map: [ms until heard, gaps, relays] %1", _second]] call autotest_fnc_log;
        ["with the map: heard within 1 s", (_second select 0) >= 0 && { (_second select 0) < 1000 }, _second select 0] call autotest_fnc_check;
        ["with the map: no gap", _second select 1, 0] call autotest_fnc_checkEqual;

        ["acrex_relay_set_maxRelays", 1, 0, "server"] call CBA_settings_fnc_set;
        ["queue empty again", (_ctx get "radios") call (_ctx get "idle")] call autotest_fnc_check;
    }, 600],

    ["No relay has contact: the rejected ones and the direct path are asked too", {
        params ["_ctx"];
        if !("idle" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "", "_rx"];
        ["queue empty", (_ctx get "radios") call (_ctx get "idle")] call autotest_fnc_check;
        private _relays = call acrex_relay_fnc_getRelays;
        private _useful = _relays select 7;
        [_useful get "object", false] call acrex_relay_fnc_setRelayActive;
        { _x call { { _this deleteAt _x } forEach (keys _this) } } forEach [acrex_relay_legs, acrex_relay_directQuality, acrex_relay_relayInUse, acrex_relay_noContact];
        missionNamespace setVariable [_tx + "_running_count", 0];
        missionNamespace setVariable [_tx + "_best_signal", -992];
        missionNamespace setVariable [_tx + "_best_ant", ""];

        // leg 2 of the seven relays near the speaker: LOS Simple finds no contact, Multipath has to be asked anyway
        private _ids = (_relays select [0, 7]) apply { _x get "id" };
        private _keys = _ids apply { format ["acrex_relay_%1_%2_0", _x, _rx] };
        private _start = diag_tickTime;
        // one request at a time, and after a slow one a pause of ten times as long: [time sent, seconds since the last slow
        // one, seconds that one took]
        acrex_relay_rejected = ["", -1e6, 0, -1e6, [0, 0, 0], [0, 0, 0]];
        private _sent = [];
        private _all = [{
            params ["_args", "_keys", "_sent"];
            isNil { _args call acrex_relay_fnc_getSignal };       // unscheduled, as ACRE2 calls it
            acrex_relay_rejected params ["", "_since", "_slowTime", "_slowEnd"];
            if (_since > 0 && { _sent isEqualTo [] || { (_sent select -1) select 0 != _since } }) then { _sent pushBack [_since, _since - _slowEnd, _slowTime] };
            _keys findIf { !(_x in acrex_relay_legs) } == -1 && { (_args select 3) + ">" + (_args select 2) in acrex_relay_directQuality }
        }, 400, [[_ctx get "f", 5000, _rx, _tx], _keys, _sent]] call autotest_fnc_waitFor;
        [format ["FALLBACK requests: [s after the start, s since the last slow one, s that took] %1", _sent apply { [round ((_x select 0) - _start), round (_x select 1), _x select 2] }]] call autotest_fnc_log;
        ["after a slow request none before ten times its duration", _sent findIf { (_x select 1) >= 0 && { (_x select 1) < 10 * (_x select 2) } }, -1] call autotest_fnc_checkEqual;
        private _estimates = _ids apply { round ((acrex_relay_legs getOrDefault [format ["acrex_relay_estimate_%1_%2", _x, _rx], [-992]]) select 0) };
        [format ["FALLBACK all asked after %1 ms | LOS Simple, relays to receiver %2 dBm", round (1000 * (diag_tickTime - _start)), _estimates]] call autotest_fnc_log;
        ["LOS Simple rejects all seven", _estimates findIf { _x > -118 || { _x == -992 } }, -1] call autotest_fnc_checkEqual;
        ["still all seven relays and the direct path asked", _all, _keys select { !(_x in acrex_relay_legs) }] call autotest_fnc_check;

        [_useful get "object", true] call acrex_relay_fnc_setRelayActive;
        ["queue empty again", (_ctx get "radios") call (_ctx get "idle")] call autotest_fnc_check;
    }, 700],

    ["Cleanup", {
        params ["_ctx"];
        { [_x] call acrex_relay_fnc_removeRelay } forEach ((call acrex_relay_fnc_getRelays) apply { _x get "object" });
        { deleteVehicle _x } forEach (_ctx getOrDefault ["objects", []]);
        if ("maxRelays" in _ctx) then { ["acrex_relay_set_maxRelays", _ctx get "maxRelays", 0, "server"] call CBA_settings_fnc_set };
        if ("model" in _ctx) then { acre_sys_signal_signalModel = _ctx get "model" };
        acrex_relay_trackRelayUse = false;
        ["no relays left", [{ (call acrex_relay_fnc_getRelays) isEqualTo [] }, 5] call autotest_fnc_waitFor] call autotest_fnc_check;
    }]
]
