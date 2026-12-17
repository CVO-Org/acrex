/*
* Author: Zorn
* Suite: relay signal calculation (issue #4, part of #2).
* Two AN/PRC-152 lie on the ground 7.5 km apart (transmitter A, receiver B); a relay stands in the middle.
* VR is flat, so every signal is strong at full power: the tests call the relay signal function with a tiny
* transmit power (LOW_POWER mW) - the direct path is then weak, while the relay sends leg 2 with its own 5 W.
* Rack radios are kept out of the radio pairs: ACRE2's antenna search writes script errors for them (see #3).
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* [["relaySignal"]] spawn autotest_fnc_runAll;
*
* Public: No
*/

#define LOW_POWER 0.001
// for a first leg of 6.5 km: with LOW_POWER it is just below the sensitivity in the multipath model (-119 dBm)
#define LEG_POWER 0.01

// globals: the tests run later, from autotest_fnc_runAll. Every suite about relays starts with this, so that one which has ended early
// leaves nothing behind for the next: no relays, the settings and ACRE2's signal model as at the start, an empty backpack of its own
autotest_relay_model = acre_sys_signal_signalModel;
autotest_relay_fnc_reset = {
    { [_x, true] call acrex_relay_fnc_removeRelay } forEach ((call acrex_relay_fnc_getRelays) apply { _x get "object" });
    {
        _x params ["_setting", "_value"];
        [_setting, _value, 0, "server"] call CBA_settings_fnc_set;
    } forEach [["acrex_relay_set_enabled", true], ["acrex_relay_set_maxRelays", 3], ["acrex_relay_set_loss", 15]];
    [{ acrex_relay_set_enabled && { round acrex_relay_set_maxRelays == 3 } && { round acrex_relay_set_loss == 15 } }, 5] call autotest_fnc_waitFor;
    acre_sys_signal_signalModel = autotest_relay_model;
    acrex_relay_directSignalFunc = acrex_relay_acreSignalFunc;
    removeBackpackGlobal player;
    player addBackpackGlobal "B_Kitbag_rgr";
    clearAllItemsFromBackpack player;
};

[
    ["Relay addon loaded, signal function registered", {
        params ["_ctx"];
        private _ready = [{ ACRE_DATA_SYNCED && { !isNil "ACRE_SERVER_INIT" } && { ACRE_MAP_LOADED } }, 60] call autotest_fnc_waitFor;
        ["ACRE data synced, server init, map loaded", _ready] call autotest_fnc_check;

        ["CfgPatches acrex_relay", isClass (configFile >> "CfgPatches" >> "acrex_relay")] call autotest_fnc_check;
        private _missing = ("true" configClasses (configFile >> "CfgFunctions" >> "acrex_relay" >> "relay")) apply { configName _x } select {
            isNil { missionNamespace getVariable ("acrex_relay_fnc_" + _x) }
        };
        ["every relay function compiled", _missing, []] call autotest_fnc_checkEqual;
        ["setting acrex_relay_set_enabled is on", missionNamespace getVariable ["acrex_relay_set_enabled", false]] call autotest_fnc_check;
        ["relay list exists and is public", !isNil "acrex_relay_relays"] call autotest_fnc_check;

        // postInit registered it: only registerSignalFunc sets the direct path
        ["postInit registered the relay signal function (direct path set)", !isNil "acrex_relay_directSignalFunc"] call autotest_fnc_check;

        call autotest_relay_fnc_reset;
        // suites before this one (acreFoundations) set and clear ACRE's custom signal function
        autotest_modelBefore = acre_sys_signal_signalModel;
        // and without the loss per relay, they compare with the weakest section
        autotest_lossBefore = acrex_relay_set_loss;
        ["acrex_relay_set_loss", 0, 0, "server"] call CBA_settings_fnc_set;
        // one relay per transmission: these tests count requests, as before relay chains (suite relayChains)
        autotest_maxRelaysBefore = acrex_relay_set_maxRelays;
        ["acrex_relay_set_maxRelays", 1, 0, "server"] call CBA_settings_fnc_set;
        ["one relay per transmission", [{ acrex_relay_set_maxRelays == 1 }, 5] call autotest_fnc_waitFor] call autotest_fnc_check;
        acre_sys_signal_signalModel = 2;
        [format ["signal model for this suite: LOS Multipath (the profile has %1)", autotest_modelBefore]] call autotest_fnc_log;
        call acrex_relay_fnc_registerSignalFunc;
        ["ACRE's custom signal function is the relay wrapper",
            (missionNamespace getVariable ["acre_sys_signal_customSignalFunc", {}]) isEqualTo acrex_relay_signalFuncWrapper] call autotest_fnc_check;
        ["the custom signal function can still be replaced (not final)",
            !isFinal (missionNamespace getVariable ["acre_sys_signal_customSignalFunc", {}])] call autotest_fnc_check;
    }, 90],

    ["Setup: transmitter and receiver on the ground 7.5 km apart", {
        params ["_ctx"];
        _ctx set ["playerPos", getPosASL player];
        _ctx set ["playerDir", getDir player];
        _ctx set ["objects", []];
        if (backpack player isEqualTo "") then {
            player addBackpack "B_AssaultPack_rgr";
            _ctx set ["addedBackpack", true];
        };

        private _before = [] call acre_api_fnc_getCurrentRadioList;
        for "_i" from 1 to 3 do { player addItemToBackpack "ACRE_PRC152" };
        private _got = [{
            count ((([] call acre_api_fnc_getCurrentRadioList) - _this) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" }) >= 3
        }, 30, _before] call autotest_fnc_waitFor;
        private _radios = (([] call acre_api_fnc_getCurrentRadioList) - _before) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" };
        ["three PRC-152 with IDs within 30 s", _got, _radios] call autotest_fnc_check;
        if (count _radios < 3) exitWith { autotest_endSuite = format ["only %1 of 3 radios", count _radios] };
        _ctx set ["radios", _radios];
        _radios params ["_tx", "_rx"];

        private _posA = AGLToASL [500, 2000, 0];
        private _posB = AGLToASL [8000, 2000, 0];
        _ctx set ["posA", _posA];
        _ctx set ["posB", _posB];

        {
            _x params ["_radio", "_pos"];
            private _holder = objNull;
            isNil {
                _holder = createVehicle ["GroundWeaponHolder", ASLToATL _pos, [], 0, "CAN_COLLIDE"];
                _holder addItemCargoGlobal [_radio, 1];
                player removeItem _radio;
            };
            (_ctx get "objects") pushBack _holder;
            private _moved = [{ private _o = [_this select 0] call acre_sys_radio_fnc_getRadioObject; !isNil "_o" && { _o isEqualTo (_this select 1) } }, 20, [_radio, _holder]] call autotest_fnc_waitFor;
            [format ["%1 lies on the ground (getRadioObject = holder) within 20 s", _radio], _moved] call autotest_fnc_check;
        } forEach [[_tx, _posA], [_rx, _posB]];

        // both radios on the same channel: the default preset gives every PRC-152 the same first channel
        private _fTx = ([_tx, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "frequencyTX";
        private _fRx = ([_rx, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "frequencyRX";
        ["transmitter and receiver on the same frequency", _fTx, _fRx] call autotest_fnc_checkEqual;
        _ctx set ["frequency", _fTx];
        _ctx set ["txAntennas", [_tx] call acre_sys_components_fnc_findAntenna];
        [format ["antennas tx %1 | rx %2", (_ctx get "txAntennas") apply { _x select 0 }, ([_rx] call acre_sys_components_fnc_findAntenna) apply { _x select 0 }]] call autotest_fnc_log;

        // signal of the pair as ACRE asks for it every 0.2 s: call repeatedly so the asynchronous legs arrive
        private _fnc_measure = {
            params ["_tx", "_rx", "_f", "_mW"];
            acrex_relay_trackRelayUse = true;
            missionNamespace setVariable [_tx + "_running_count", 0];
            missionNamespace setVariable [_tx + "_best_signal", -992];
            missionNamespace setVariable [_tx + "_best_ant", ""];
            private _result = [0, -992];
            for "_i" from 1 to 10 do {
                isNil { _result = [_f, _mW, _rx, _tx] call acrex_relay_fnc_getSignal };      // unscheduled, as ACRE2 calls it
                uiSleep 0.25;
            };
            [_result, acrex_relay_lastRelayUse getOrDefault [_tx + ">" + _rx, "?"]]
        };
        _ctx set ["measure", _fnc_measure];

        // the direct path without any relay
        private _direct = [_tx, _rx, _fTx, LOW_POWER] call _fnc_measure;
        [format ["direct A -> B at %1 mW: %2", LOW_POWER, _direct]] call autotest_fnc_log;
        ["direct signal known (not -992)", ((_direct select 0) select 1) != -992, _direct] call autotest_fnc_check;
        ["direct signal weak at low power (quality < 0.5)", ((_direct select 0) select 0) < 0.5, _direct] call autotest_fnc_check;
        ["no relay used", _direct select 1, ""] call autotest_fnc_checkEqual;
        _ctx set ["direct", (_direct select 0) select 0];
    }, 120],

    ["A relay in the middle improves the signal", {
        params ["_ctx"];
        if !("direct" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_rx"];
        private _mid = ((_ctx get "posA") vectorAdd (_ctx get "posB")) vectorMultiply 0.5;
        private _mast = createVehicle ["Land_TTowerSmall_1_F", ASLToATL _mid, [], 0, "CAN_COLLIDE"];
        (_ctx get "objects") pushBack _mast;
        _ctx set ["mast", _mast];

        ["addRelay accepted", [_mast, [["height", 6], ["power", 5000]]] call acrex_relay_fnc_addRelay] call autotest_fnc_check;
        private _relays = call acrex_relay_fnc_getRelays;
        ["one relay in the list", count _relays, 1] call autotest_fnc_checkEqual;
        private _relay = _relays param [0, createHashMap];
        ["relay object", _relay getOrDefault ["object", objNull], _mast] call autotest_fnc_checkEqual;
        ["relay defaults: antenna, active, no radio", [_relay get "antenna", _relay get "active", _relay get "radio"], ["ACRE_643CM_VHF_TNC", true, ""]] call autotest_fnc_checkEqual;
        _ctx set ["relayId", _relay get "id"];

        private _withRelay = [_tx, _rx, _ctx get "frequency", LOW_POWER] call (_ctx get "measure");
        [format ["A -> relay -> B: %1 (direct %2)", _withRelay, _ctx get "direct"]] call autotest_fnc_log;
        ["quality over the relay better than direct", ((_withRelay select 0) select 0) > (_ctx get "direct"), [(_withRelay select 0) select 0, _ctx get "direct"]] call autotest_fnc_check;
        ["signal value is a real dBm (not -992)", ((_withRelay select 0) select 1) != -992, _withRelay] call autotest_fnc_check;
        ["the relay is recorded as used", _withRelay select 1, _relay get "id"] call autotest_fnc_checkEqual;
        _ctx set ["relayQuality", (_withRelay select 0) select 0];

        // ACRE's own entry point goes through the relay function too
        private _viaAcre = [_ctx get "frequency", LOW_POWER, _rx, _tx] call acre_sys_signal_fnc_getSignal;
        ["acre_sys_signal_fnc_getSignal returns the relay result", (_viaAcre select 0) > (_ctx get "direct"), [_viaAcre, _ctx get "direct"]] call autotest_fnc_check;
    }, 60],

    ["A weak relay doesn't make it worse", {
        params ["_ctx"];
        if !("mast" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_rx"];
        private _mast = _ctx get "mast";

        // same relay, but it sends leg 2 with almost no power: worse than the direct path
        [_mast, [["power", 0.00001]]] call acrex_relay_fnc_addRelay;
        private _result = [_tx, _rx, _ctx get "frequency", LOW_POWER] call (_ctx get "measure");
        [format ["relay with 0.00001 mW: %1 (direct %2)", _result, _ctx get "direct"]] call autotest_fnc_log;
        ["quality equals the direct path", abs (((_result select 0) select 0) - (_ctx get "direct")) < 0.02, [(_result select 0) select 0, _ctx get "direct"]] call autotest_fnc_check;
        ["no relay used", _result select 1, ""] call autotest_fnc_checkEqual;

        // back to 5 W
        [_mast, [["power", 5000]]] call acrex_relay_fnc_addRelay;
        _ctx set ["relayId", ((call acrex_relay_fnc_getRelays) param [0, createHashMap]) getOrDefault ["id", -1]];
    }, 60],

    ["Relay switched off, destroyed or own radio: direct path only", {
        params ["_ctx"];
        if !("mast" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_rx", "_spare"];
        private _mast = _ctx get "mast";
        private _measure = _ctx get "measure";
        private _f = _ctx get "frequency";

        // switched off
        ["setRelayActive false accepted", [_mast, false] call acrex_relay_fnc_setRelayActive] call autotest_fnc_check;
        ["relay marked inactive", (call acrex_relay_fnc_getRelays) apply { _x get "active" }, [false]] call autotest_fnc_checkEqual;
        private _off = [_tx, _rx, _f, LOW_POWER] call _measure;
        ["off: no relay used", _off select 1, ""] call autotest_fnc_checkEqual;
        ["off: quality back to direct", abs (((_off select 0) select 0) - (_ctx get "direct")) < 0.02, [_off, _ctx get "direct"]] call autotest_fnc_check;

        [_mast, true] call acrex_relay_fnc_setRelayActive;
        private _on = [_tx, _rx, _f, LOW_POWER] call _measure;
        ["on again: relay used", _on select 1, _ctx get "relayId"] call autotest_fnc_checkEqual;

        // the transmitting radio is the relay's own radio (someone transmits over the relay)
        [_mast, [["radio", _tx]]] call acrex_relay_fnc_addRelay;
        private _own = [_tx, _rx, _f, LOW_POWER] call _measure;
        ["own radio as transmitter: no relay used", _own select 1, ""] call autotest_fnc_checkEqual;

        // relay radio is another radio: its power counts (5 W PRC-152 * factor 2)
        [_mast, [["radio", _spare], ["powerFactor", 2]]] call acrex_relay_fnc_addRelay;
        private _relay = (call acrex_relay_fnc_getRelays) param [0, createHashMap];
        ["replacing the settings keeps one relay", count (call acrex_relay_fnc_getRelays), 1] call autotest_fnc_checkEqual;
        private _spareMW = ([_spare, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "power";
        ["relay power = radio power * factor", [_relay] call acrex_relay_fnc_getRelayPower, _spareMW * 2] call autotest_fnc_checkEqual;
        private _spareRelay = [_tx, _rx, _f, LOW_POWER] call _measure;
        ["relay with its own radio is used", _spareRelay select 1, _relay get "id"] call autotest_fnc_checkEqual;
        _ctx set ["relayId", _relay get "id"];

        // destroyed
        _mast setDamage [1, false];
        private _dead = [_tx, _rx, _f, LOW_POWER] call _measure;
        [format ["destroyed: %1", _dead]] call autotest_fnc_log;
        ["destroyed: no relay used", _dead select 1, ""] call autotest_fnc_checkEqual;
    }, 90],

    ["Relay setting off, removeRelay, deleted objects", {
        params ["_ctx"];
        if !("mast" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_rx"];
        private _f = _ctx get "frequency";

        // a working relay again, then the CBA setting off
        private _mid = ((_ctx get "posA") vectorAdd (_ctx get "posB")) vectorMultiply 0.5;
        private _mast2 = createVehicle ["Land_TTowerSmall_1_F", ASLToATL (_mid vectorAdd [0, 20, 0]), [], 0, "CAN_COLLIDE"];
        (_ctx get "objects") pushBack _mast2;
        [_mast2] call acrex_relay_fnc_addRelay;
        ["setting off", ["acrex_relay_set_enabled", false, 0, "server"] call CBA_settings_fnc_set] call autotest_fnc_check;
        private _disabled = [_tx, _rx, _f, LOW_POWER] call (_ctx get "measure");
        ["setting off: no relay used", _disabled select 1, ""] call autotest_fnc_checkEqual;
        ["acrex_relay_set_enabled", true, 0, "server"] call CBA_settings_fnc_set;
        private _enabled = [_tx, _rx, _f, LOW_POWER] call (_ctx get "measure");
        ["setting on: new relay used", (_enabled select 1) isNotEqualTo "", _enabled] call autotest_fnc_check;

        // removeRelay; the destroyed first mast stays in the list until its object is deleted
        [_mast2] call acrex_relay_fnc_removeRelay;
        ["removeRelay drops the second mast", (call acrex_relay_fnc_getRelays) findIf { (_x get "object") isEqualTo _mast2 }, -1] call autotest_fnc_checkEqual;
        deleteVehicle (_ctx get "mast");
        private _gone = [{ (call acrex_relay_fnc_getRelays) isEqualTo [] }, 5] call autotest_fnc_waitFor;
        ["deleted relay object drops out of getRelays", _gone, call acrex_relay_fnc_getRelays] call autotest_fnc_check;
    }, 60],

    ["A custom signal function set before is kept for the direct path", {
        params ["_ctx"];
        if !("radios" in _ctx) exitWith { ["setup missing"] call autotest_fnc_skip };
        (_ctx get "radios") params ["_tx", "_rx"];

        [{ [0.33, -70] }] call acre_api_fnc_setCustomSignalFunc;
        call acrex_relay_fnc_registerSignalFunc;
        ["relay wrapper registered again", acre_sys_signal_customSignalFunc isEqualTo acrex_relay_signalFuncWrapper] call autotest_fnc_check;
        ["without relays: the earlier function's value", [_ctx get "frequency", LOW_POWER, _rx, _tx] call acrex_relay_fnc_getSignal, [0.33, -70]] call autotest_fnc_checkEqual;

        // back to the normal state: no other function, relay wrapper with ACRE's own direct path
        [{}] call acre_api_fnc_setCustomSignalFunc;
        call acrex_relay_fnc_registerSignalFunc;
        private _direct = [_ctx get "frequency", LOW_POWER, _rx, _tx] call acrex_relay_fnc_getSignal;
        ["direct path is ACRE's again (not the fixed 0.33)", _direct isNotEqualTo [0.33, -70], _direct] call autotest_fnc_check;
    }, 30],

    ["Cleanup", {
        params ["_ctx"];
        { [_x] call acrex_relay_fnc_removeRelay } forEach ((call acrex_relay_fnc_getRelays) apply { _x get "object" });
        { deleteVehicle _x } forEach (_ctx getOrDefault ["objects", []]);
        { player removeItem _x } forEach (_ctx getOrDefault ["radios", []]);
        if (_ctx getOrDefault ["addedBackpack", false]) then { removeBackpack player };
        if ("playerPos" in _ctx) then {
            player setPosASL (_ctx get "playerPos");
            player setDir (_ctx get "playerDir");
        };
        ["acrex_relay_set_enabled", true, 0, "server"] call CBA_settings_fnc_set;
        ["no relays left", call acrex_relay_fnc_getRelays, []] call autotest_fnc_checkEqual;
        ["relay wrapper still registered", (missionNamespace getVariable ["acre_sys_signal_customSignalFunc", {}]) isEqualTo acrex_relay_signalFuncWrapper] call autotest_fnc_check;
    }],

    ["Leg 1 limits: relay close to the receiver, far from the transmitter", {
        params ["_ctx"];
        private _objects = [];
        _ctx set ["legObjects", _objects];
        if (backpack player isEqualTo "") then {
            player addBackpack "B_AssaultPack_rgr";
            _ctx set ["legBackpack", true];
        };
        private _before = [] call acre_api_fnc_getCurrentRadioList;
        for "_i" from 1 to 2 do { player addItemToBackpack "ACRE_PRC152" };
        [{ count ((([] call acre_api_fnc_getCurrentRadioList) - _this) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" }) >= 2 }, 30, _before] call autotest_fnc_waitFor;
        private _radios = (([] call acre_api_fnc_getCurrentRadioList) - _before) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" };
        _ctx set ["legRadios", _radios];
        ["two PRC-152", count _radios, 2] call autotest_fnc_checkEqual;
        if (count _radios < 2) exitWith {};
        _radios params ["_tx", "_rx"];

        {
            _x params ["_radio", "_pos"];
            private _holder = objNull;
            isNil {
                _holder = createVehicle ["GroundWeaponHolder", ASLToATL _pos, [], 0, "CAN_COLLIDE"];
                _holder addItemCargoGlobal [_radio, 1];
                player removeItem _radio;
            };
            _objects pushBack _holder;
            [{ private _o = [_this select 0] call acre_sys_radio_fnc_getRadioObject; !isNil "_o" && { _o isEqualTo (_this select 1) } }, 20, [_radio, _holder]] call autotest_fnc_waitFor;
        } forEach [[_tx, AGLToASL [500, 4000, 0]], [_rx, AGLToASL [8000, 4000, 0]]];

        // 1 km from the receiver, high antenna, 5 W: leg 2 is strong, leg 1 (6.5 km at low power) is the limit
        private _mast = createVehicle ["Land_TTowerSmall_1_F", [7000, 4000, 0], [], 0, "CAN_COLLIDE"];
        _objects pushBack _mast;
        [_mast, [["height", 30], ["power", 5000]]] call acrex_relay_fnc_addRelay;
        private _id = ((call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _mast } select 0) get "id";

        private _f = ([_tx, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "frequencyTX";
        private _result = [_tx, _rx, _f, LEG_POWER] call (_ctx get "measure");
        private _leg1 = (acrex_relay_legs getOrDefault [format ["acrex_relay_%1_0_%2", _tx, _id], [-992]]) select 0;
        private _leg2 = (acrex_relay_legs getOrDefault [format ["acrex_relay_%1_%2_0", _id, _rx], [-992]]) select 0;
        private _px1 = [_leg1, _rx] call acrex_relay_fnc_dbmToPx;
        private _px2 = [_leg2, _rx] call acrex_relay_fnc_dbmToPx;
        [format ["relay 1 km from the receiver: %1 | leg 1 %2 dBm (%3) | leg 2 %4 dBm (%5)", _result, _leg1, _px1, _leg2, _px2]] call autotest_fnc_log;

        ["relay used", _result select 1, _id] call autotest_fnc_checkEqual;
        ["leg 1 weaker than leg 2", _px1 < _px2, [_px1, _px2]] call autotest_fnc_check;
        ["quality = leg 1 (the weaker leg)", abs (((_result select 0) select 0) - _px1) < 0.001, [(_result select 0) select 0, _px1]] call autotest_fnc_check;

        // legs still being calculated: "pending" while nothing can be heard, so ACRE2 holds the transmission back
        private _directFunc = acrex_relay_directSignalFunc;
        uiSleep 1;
        acrex_relay_directSignalFunc = { [0, -150] };
        acrex_relay_legs = createHashMap;
        private _first = [];
        isNil { _first = [_f, LEG_POWER, _rx, _tx] call acrex_relay_fnc_getSignal };
        ["direct not audible, legs unknown: pending", _first, [0, -992]] call autotest_fnc_checkEqual;
        private _answers = [_first];
        private _heard = [{
            params ["_args", "_answers"];
            private _answer = [];
            isNil { _answer = _args call acrex_relay_fnc_getSignal };
            _answers pushBack _answer;
            (_answer select 0) > 0
        }, 5, [[_f, LEG_POWER, _rx, _tx], _answers]] call autotest_fnc_waitFor;
        ["then heard over the relay", _heard, _answers param [count _answers - 1]] call autotest_fnc_check;
        ["only pending before that, never 'no signal'", _answers findIf { (_x select 0) <= 0 && { (_x select 1) != -992 } }, -1] call autotest_fnc_checkEqual;

        acrex_relay_directSignalFunc = { [0.33, -70] };
        uiSleep 1;
        acrex_relay_legs = createHashMap;
        ["direct audible, legs unknown: direct value", [_f, LEG_POWER, _rx, _tx] call acrex_relay_fnc_getSignal, [0.33, -70]] call autotest_fnc_checkEqual;
        [_mast, false] call acrex_relay_fnc_setRelayActive;
        acrex_relay_directSignalFunc = { [0, -150] };
        ["relay off: no signal, not pending", [_f, LEG_POWER, _rx, _tx] call acrex_relay_fnc_getSignal, [0, -150]] call autotest_fnc_checkEqual;
        acrex_relay_directSignalFunc = _directFunc;

        // registering twice keeps a foreign direct function (review 7)
        private _custom = { [0.33, -70] };
        [_custom] call acre_api_fnc_setCustomSignalFunc;
        call acrex_relay_fnc_registerSignalFunc;
        call acrex_relay_fnc_registerSignalFunc;
        ["second registration keeps the foreign direct function", acrex_relay_directSignalFunc isEqualTo _custom] call autotest_fnc_check;
        [{}] call acre_api_fnc_setCustomSignalFunc;
        call acrex_relay_fnc_registerSignalFunc;

        [_mast] call acrex_relay_fnc_removeRelay;
        { deleteVehicle _x } forEach _objects;
        { player removeItem _x } forEach _radios;
        if (_ctx getOrDefault ["legBackpack", false]) then { removeBackpack player };
        ["no relays left", [{ (call acrex_relay_fnc_getRelays) isEqualTo [] }, 5] call autotest_fnc_waitFor] call autotest_fnc_check;
    }, 120],

    ["At most three relays, values kept while nobody moves", {
        params ["_ctx"];
        private _objects = [];
        private _addedBackpack = backpack player isEqualTo "";
        if (_addedBackpack) then { player addBackpack "B_AssaultPack_rgr" };
        private _before = [] call acre_api_fnc_getCurrentRadioList;
        for "_i" from 1 to 2 do { player addItemToBackpack "ACRE_PRC152" };
        [{ count ((([] call acre_api_fnc_getCurrentRadioList) - _this) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" }) >= 2 }, 30, _before] call autotest_fnc_waitFor;
        private _radios = (([] call acre_api_fnc_getCurrentRadioList) - _before) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" };
        ["two PRC-152", count _radios, 2] call autotest_fnc_checkEqual;
        if (count _radios < 2) exitWith {};
        _radios params ["_tx", "_rx"];
        private _holders = [];
        {
            _x params ["_radio", "_pos"];
            private _holder = objNull;
            isNil {
                _holder = createVehicle ["GroundWeaponHolder", _pos, [], 0, "CAN_COLLIDE"];
                _holder addItemCargoGlobal [_radio, 1];
                player removeItem _radio;
            };
            _holders pushBack _holder;
            [{ private _o = [_this select 0] call acre_sys_radio_fnc_getRadioObject; !isNil "_o" && { _o isEqualTo (_this select 1) } }, 20, [_radio, _holder]] call autotest_fnc_waitFor;
        } forEach [[_tx, [500, 6000, 0]], [_rx, [8000, 6000, 0]]];
        _objects append _holders;

        // seven relays on the direct line that hardly send, and one further away that works: the last in the order
        private _masts = [];
        for "_i" from 1 to 7 do { _masts pushBack createVehicle ["Land_TTowerSmall_1_F", [3000 + 300 * _i, 6000, 0], [], 0, "CAN_COLLIDE"] };
        _masts pushBack createVehicle ["Land_TTowerSmall_1_F", [4250, 7500, 0], [], 0, "CAN_COLLIDE"];
        _objects append _masts;
        { [_x, [["height", 30], ["power", [0.0000000001, 5000] select (_forEachIndex == 7)]]] call acrex_relay_fnc_addRelay } forEach _masts;
        private _good = ((call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo (_masts select 7) } select 0) get "id";

        private _f = ([_tx, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "frequencyTX";
        private _args = [_f, 5000, _rx, _tx];
        private _directFunc = acrex_relay_directSignalFunc;
        private _fnc_reset = {
            // answers still on their way would fill the empty leg list again
            [{ (values acrex_relay_legs) findIf { _x select 2 } == -1 }, 10] call autotest_fnc_waitFor;
            { _x call { { _this deleteAt _x } forEach (keys _this) } } forEach [acrex_relay_legs, acrex_relay_directQuality, acrex_relay_relayInUse, acrex_relay_noContact];
        };
        // unscheduled, as ACRE2 calls it (sys_core fnc_speaking, a per-frame handler). A scheduled script can be suspended
        // inside ACRE2's fnc_callExt, between sending a request and storing its callback: the answer is then lost
        autotest_ask = { private _args = _this; private _answer = []; isNil { _answer = _args call acrex_relay_fnc_getSignal }; _answer };
        private _fnc_ask = autotest_ask;
        private _fnc_heard = { (_this call autotest_ask) select 0 > 0 };
        acrex_relay_trackRelayUse = true;

        {
            _x params ["_model", "_name"];
            acre_sys_signal_signalModel = _model;
            [format ["signal model %1 (%2)", _model, _name]] call autotest_fnc_log;

            // nothing to hear directly
            autotest_directCalls = 0;
            acrex_relay_directSignalFunc = { autotest_directCalls = autotest_directCalls + 1; [0, -150] };
            call _fnc_reset;
            private _fnc_count = { { !("_estimate_" in _x) } count (keys acrex_relay_legs) };
            private _first = _args call _fnc_ask;
            [_name + ": first answer pending", _first, [0, -992]] call autotest_fnc_checkEqual;

            // new legs per call. Multipath: first only the fast model, the legs as soon as it has answered
            private _newLegs = [call _fnc_count];
            [_name + ": legs asked in the first call", _newLegs select 0, [6, 0] select (_model == 2)] call autotest_fnc_checkEqual;
            private _start = diag_tickTime;
            private _heard = [{
                params ["_args", "_fnc_count", "_newLegs"];
                private _before = call _fnc_count;
                private _answer = _args call autotest_ask;
                _newLegs pushBack ((call _fnc_count) - _before);
                _answer select 0 > 0
            }, 5, [_args, _fnc_count, _newLegs]] call autotest_fnc_waitFor;
            [_name + ": both legs of three relays per call, no more", selectMax _newLegs <= 6, _newLegs select { _x > 0 }] call autotest_fnc_check;
            [_name + ": the eighth relay is found", [_heard, acrex_relay_lastRelayUse get (_tx + ">" + _rx)], [true, _good]] call autotest_fnc_checkEqual;
            [format ["%1: heard after %2 ms", _name, round (1000 * (diag_tickTime - _start))]] call autotest_fnc_log;

            // it stays in use and nothing is calculated again while nobody moves
            for "_i" from 1 to 10 do { _args call _fnc_ask; uiSleep 0.2 };
            private _legs = { ((keys acrex_relay_legs) apply { [_x, (acrex_relay_legs get _x) select 1] }) select { format ["_%1", _good] in (_x select 0) && { !("_estimate_" in (_x select 0)) } } };
            private _requests = call _legs;
            private _direct = autotest_directCalls;
            for "_i" from 1 to 10 do { _args call _fnc_ask; uiSleep 0.2 };
            [_name + ": nobody moves, no new request for this relay", call _legs, _requests] call autotest_fnc_checkEqual;
            [_name + ": still over the same relay", acrex_relay_lastRelayUse get (_tx + ">" + _rx), _good] call autotest_fnc_checkEqual;

            [_name + ": direct signal asked at most once in these 2 s", autotest_directCalls - _direct <= 1, autotest_directCalls - _direct] call autotest_fnc_check;

            // receiver 20 m further: the old value counts until the new one is there
            (_holders select 1) setPosATL [8020, 6000, 0];
            uiSleep 0.5;
            [_name + ": moved 20 m, still heard at once", (_args call _fnc_ask) select 0 > 0] call autotest_fnc_check;
            [_name + ": moved 20 m, calculated again", (call _legs) isNotEqualTo _requests] call autotest_fnc_check;

            // 2 km further: the old value is worth nothing
            [{ (values acrex_relay_legs) findIf { _x select 2 } == -1 }, 10] call autotest_fnc_waitFor;
            (_holders select 1) setPosATL [8000, 8000, 0];
            uiSleep 0.5;
            [_name + ": moved 2 km, pending", _args call _fnc_ask, [0, -992]] call autotest_fnc_checkEqual;
            [_name + ": then heard again", [_fnc_heard, 5, _args] call autotest_fnc_waitFor] call autotest_fnc_check;
            (_holders select 1) setPosATL [8000, 6000, 0];
            uiSleep 0.5;

            // the way back: the direct signal gets good while the relay carries the call
            call _fnc_reset;
            acrex_relay_directSignalFunc = { autotest_directCalls = autotest_directCalls + 1; [0, -150] };
            [_fnc_heard, 5, _args] call autotest_fnc_waitFor;
            for "_i" from 1 to 5 do { _args call _fnc_ask; uiSleep 0.2 };
            acrex_relay_directSignalFunc = { autotest_directCalls = autotest_directCalls + 1; [1, -20] };
            private _worst = 1;
            private _last = [0, 0];
            _start = diag_tickTime;
            private _back = [{
                params ["_args", "_values"];
                _values pushBack (_args call autotest_ask);
                (_values select -1) isEqualTo [1, -20]
            }, 15, [_args, _last]] call autotest_fnc_waitFor;
            private _ms2 = round (1000 * (diag_tickTime - _start));
            { _worst = _worst min (_x select 0) } forEach (_last select [2, count _last]);
            [format ["%1: back to the direct signal after %2 ms, lowest quality %3", _name, _ms2, _worst]] call autotest_fnc_log;
            [_name + ": back to the direct signal within 12 s", _back && { _ms2 < 12000 }, _ms2] call autotest_fnc_check;
            [_name + ": the call didn't drop on the way", _worst > 0, _worst] call autotest_fnc_check;

            // the same, but the receiver moves 100 m: asked sooner
            call _fnc_reset;
            acrex_relay_directSignalFunc = { [0, -150] };
            [_fnc_heard, 5, _args] call autotest_fnc_waitFor;
            for "_i" from 1 to 5 do { _args call _fnc_ask; uiSleep 0.2 };
            acrex_relay_directSignalFunc = { [1, -20] };
            (_holders select 1) setPosATL [8000, 6100, 0];
            uiSleep 0.5;
            [_name + ": moved 100 m, direct signal asked within 3 s", [{ (_this call autotest_ask) isEqualTo [1, -20] }, 3, _args] call autotest_fnc_waitFor] call autotest_fnc_check;
            (_holders select 1) setPosATL [8000, 6000, 0];
            uiSleep 0.5;

            // receiver in a fast vehicle, 60 m/s for 20 s, and ACRE2 needs 3 s for each direct signal: not asked all the time
            call _fnc_reset;
            private _acreFunc = acrex_relay_acreSignalFunc;
            autotest_directCalls = 0;
            autotest_directTx = _tx;
            missionNamespace setVariable [_tx + "_running_count", 0];
            missionNamespace setVariable [_tx + "_best_signal", -992];
            acrex_relay_directSignalFunc = {
                if ((missionNamespace getVariable [autotest_directTx + "_running_count", 0]) <= 0) then {
                    autotest_directCalls = autotest_directCalls + 1;
                    missionNamespace setVariable [autotest_directTx + "_running_count", 1];
                    [{
                        missionNamespace setVariable [autotest_directTx + "_best_signal", -150];
                        missionNamespace setVariable [autotest_directTx + "_running_count", 0];
                    }, [], 3] call CBA_fnc_waitAndExecute;
                };
                [0, missionNamespace getVariable [autotest_directTx + "_best_signal", -992]]
            };
            acrex_relay_acreSignalFunc = acrex_relay_directSignalFunc;      // so it counts as ACRE2's own
            [_name + ": vehicle, heard at the start", [_fnc_heard, 5, _args] call autotest_fnc_waitFor] call autotest_fnc_check;
            private _lowest = 1;
            _start = diag_tickTime;
            while { diag_tickTime - _start < 20 } do {
                (_holders select 1) setPosATL [8000, 6000 + 60 * (diag_tickTime - _start), 0];
                uiSleep 0.1;
                _lowest = _lowest min ((_args call _fnc_ask) select 0);
            };
            [format ["%1: vehicle, %2 direct requests in 20 s, lowest quality %3", _name, autotest_directCalls, _lowest]] call autotest_fnc_log;
            [_name + ": vehicle, at most four direct requests in 20 s", autotest_directCalls <= 4, autotest_directCalls] call autotest_fnc_check;
            [_name + ": vehicle, heard over the relay all the time", _lowest > 0, _lowest] call autotest_fnc_check;
            acrex_relay_acreSignalFunc = _acreFunc;
            uiSleep 3.5;        // the last fake answer
            (_holders select 1) setPosATL [8000, 6000, 0];
            uiSleep 0.5;

            // a good direct signal: no relay is asked
            call _fnc_reset;
            acrex_relay_directSignalFunc = { [1, -20] };
            _args call _fnc_ask;        // relays and direct signal at the same time, the radios are far apart
            [{ (values acrex_relay_legs) findIf { _x select 2 } == -1 }, 10] call autotest_fnc_waitFor;
            acrex_relay_legs = createHashMap;
            [_name + ": good direct signal", _args call _fnc_ask, [1, -20]] call autotest_fnc_checkEqual;
            [_name + ": good direct signal, no relay asked", call _fnc_count, 0] call autotest_fnc_checkEqual;

            // 200 m apart with ACRE2's own direct signal: heard with its first answer
            acrex_relay_directSignalFunc = _directFunc;
            (_holders select 1) setPosATL [700, 6000, 0];
            uiSleep 1;
            call _fnc_reset;
            missionNamespace setVariable [_tx + "_running_count", 0];
            missionNamespace setVariable [_tx + "_best_signal", -992];
            missionNamespace setVariable [_tx + "_best_px", 0];
            missionNamespace setVariable [_tx + "_best_ant", ""];
            _start = diag_tickTime;
            private _near = [_fnc_heard, 5, _args] call autotest_fnc_waitFor;
            private _ms = round (1000 * (diag_tickTime - _start));
            [format ["%1: 200 m, heard within 250 ms", _name], _near && { _ms < 250 }, _ms] call autotest_fnc_check;
            [_name + ": 200 m, not over a relay", acrex_relay_lastRelayUse get (_tx + ">" + _rx), ""] call autotest_fnc_checkEqual;
            (_holders select 1) setPosATL [8000, 6000, 0];
            uiSleep 0.5;
        } forEach [[1, "LOS Simple"], [2, "LOS Multipath"]];

        // the relay in use gives one value without contact, while the seven rejected ones wait for their pause to end
        call _fnc_reset;
        autotest_directCalls = 0;
        acrex_relay_directSignalFunc = { autotest_directCalls = autotest_directCalls + 1; [0, -150] };
        acrex_relay_rejected = ["", diag_tickTime - 19, 14, diag_tickTime - 5, getPosASL acre_player, getPosASL acre_player];
        ["one weak value: heard before", [_fnc_heard, 5, _args] call autotest_fnc_waitFor] call autotest_fnc_check;
        for "_i" from 1 to 5 do { _args call _fnc_ask; uiSleep 0.2 };
        [{ (values acrex_relay_legs) findIf { _x select 2 } == -1 }, 10] call autotest_fnc_waitFor;
        private _directBefore = autotest_directCalls;
        private _weak = [];
        isNil {
            (acrex_relay_legs get format ["acrex_relay_%1_%2_0", _good, _rx]) set [0, -130];
            _weak = _args call acrex_relay_fnc_getSignal;
        };
        ["one weak value: no contact", (_weak select 0) <= 0, _weak] call autotest_fnc_check;
        (_holders select 1) setPosATL [8010, 6000, 0];      // on the move: the leg is calculated again
        private _lost = diag_tickTime;
        private _again = [_fnc_heard, 15, _args] call autotest_fnc_waitFor;
        private _gap = round (1000 * (diag_tickTime - _lost));
        [format ["one weak value: contact back after %1 ms, %2 direct requests meanwhile", _gap, autotest_directCalls - _directBefore]] call autotest_fnc_log;
        ["one weak value: contact back within 1 s", _again && { _gap < 1000 }, _gap] call autotest_fnc_check;
        acrex_relay_rejected = ["", -1e6, 0, -1e6, [0, 0, 0], [0, 0, 0]];
        (_holders select 1) setPosATL [8000, 6000, 0];
        uiSleep 0.5;

        private _ms8 = 0;
        isNil {
            private _begin = diag_tickTime;
            for "_i" from 1 to 300 do { _args call acrex_relay_fnc_getSignal };
            _ms8 = 1000 * (diag_tickTime - _begin) / 300;
        };
        [format ["eight relays, one in use: %1 ms per call", _ms8 toFixed 2]] call autotest_fnc_log;

        // only the seven relays that LOS Simple rejects are left: one request at a time
        [_masts select 7, false] call acrex_relay_fnc_setRelayActive;
        acrex_relay_directSignalFunc = { [0, -150] };
        call _fnc_reset;
        private _fnc_sent = { ((keys acrex_relay_legs) select { !("_estimate_" in _x) }) apply { (acrex_relay_legs get _x) select 1 } };
        private _fnc_open = { { !("_estimate_" in _x) && { (acrex_relay_legs get _x) select 2 } } count (keys acrex_relay_legs) };
        private _openMax = [0];
        private _allAsked = [{
            params ["_args", "_fnc_sent", "_fnc_open", "_openMax"];
            _args call autotest_ask;
            _openMax set [0, (_openMax select 0) max (call _fnc_open)];
            count (call _fnc_sent) >= 14
        }, 15, [_args, _fnc_sent, _fnc_open, _openMax]] call autotest_fnc_waitFor;
        ["rejected relays: without contact all seven are asked", _allAsked, count (call _fnc_sent)] call autotest_fnc_check;
        ["rejected relays: one request at a time", _openMax select 0, 1] call autotest_fnc_checkEqual;

        // one of them takes 14 s: its request is dated back while it is open, the answer does the rest
        call _fnc_reset;
        private _faked = [{
            private _done = false;
            isNil {
                _this call autotest_ask;
                private _id = acrex_relay_rejected select 0;
                // relay -> receiver: the other leg has contact, that doesn't count as slow for nothing
                if (format ["_%1_0", _this select 2] in _id) then {
                    (acrex_relay_legs get _id) set [1, diag_tickTime - 14];
                    acrex_relay_lastAnswer = diag_tickTime - 20;
                    _done = true;
                };
            };
            _done
        }, 5, _args] call autotest_fnc_waitFor;
        _faked = _faked && { [{ (acrex_relay_rejected select 0) isEqualTo "" }, 5] call autotest_fnc_waitFor };
        ["slow rejected request: 14 s noted", _faked && { (acrex_relay_rejected select 2) >= 14 }, acrex_relay_rejected] call autotest_fnc_check;

        // [seconds]: [requests sent meanwhile, last answer]
        private _fnc_count = {
            params ["_args", "_seconds", "_fnc_sent"];
            private _since = diag_tickTime;
            private _answer = [];
            while { diag_tickTime - _since < _seconds } do { _answer = _args call autotest_ask; uiSleep 0.1 };
            [{ _x >= _since } count (call _fnc_sent), _answer]
        };
        private _quiet = [_args, 5, _fnc_sent] call _fnc_count;
        [format ["slow rejected request: %1 more requests in the next 5 s, answer %2", _quiet select 0, _quiet select 1]] call autotest_fnc_log;
        ["slow rejected request: no second one follows", _quiet select 0, 0] call autotest_fnc_checkEqual;
        ["slow rejected request: no signal, not pending", _quiet select 1, [0, -150]] call autotest_fnc_checkEqual;

        // a teammate 200 m away starts to talk
        acrex_relay_directSignalFunc = _directFunc;
        (_holders select 1) setPosATL [700, 6000, 0];
        uiSleep 1;
        missionNamespace setVariable [_tx + "_running_count", 0];
        missionNamespace setVariable [_tx + "_best_signal", -992];
        missionNamespace setVariable [_tx + "_best_px", 0];
        missionNamespace setVariable [_tx + "_best_ant", ""];
        private _talk = diag_tickTime;
        private _teammate = [_fnc_heard, 5, _args] call autotest_fnc_waitFor;
        private _talkMs = round (1000 * (diag_tickTime - _talk));
        ["slow rejected request: teammate 200 m away heard within 250 ms", _teammate && { _talkMs < 250 }, _talkMs] call autotest_fnc_check;
        ["slow rejected request: and still no second one", { _x > _talk } count (call _fnc_sent), 0] call autotest_fnc_checkEqual;
        (_holders select 1) setPosATL [8000, 6000, 0];
        uiSleep 0.5;

        // after 50 s: still the pause of 140 s, but not for a player who has moved
        acrex_relay_directSignalFunc = { [0, -150] };
        acrex_relay_directQuality = createHashMap;
        acrex_relay_legs = createHashMap;
        acrex_relay_rejected set [3, diag_tickTime - 50];
        // the fast model first: without its values nothing is asked anyway
        private _estimated = [{
            _this call autotest_ask;
            private _estimates = (keys acrex_relay_legs) select { "_estimate_" in _x };
            count _estimates >= 14 && { _estimates findIf { (acrex_relay_legs get _x) select 3 < 0 } == -1 }
        }, 5, _args] call autotest_fnc_waitFor;
        ["after 50 s: the fast model has answered for all seven", _estimated] call autotest_fnc_check;
        ["after 50 s, not moved: no request", ([_args, 1, _fnc_sent] call _fnc_count) select 0, 0] call autotest_fnc_checkEqual;
        private _playerPos = getPosATL player;
        player setPosATL (_playerPos vectorAdd [100, 0, 0]);
        uiSleep 0.5;
        private _movedSent = ([_args, 1, _fnc_sent] call _fnc_count) select 0;
        ["after 50 s, moved 100 m: asked again", _movedSent > 0] call autotest_fnc_check;
        // the shorter pause holds from then on, not for one request only
        ["after 50 s, moved 100 m: more than one request", _movedSent > 1, _movedSent] call autotest_fnc_check;
        player setPosATL _playerPos;

        // receiver at 60 m/s for 10 s, the shorter pause is over, each direct signal takes 0.3 s: the rejected relays must not
        // keep the direct signal from being asked. Compared with the same drive without relays
        private _acreFunc2 = acrex_relay_acreSignalFunc;
        autotest_directTx = _tx;
        private _fnc_drive = {
            params ["_relaysOn"];
            { [_x, _relaysOn && { _forEachIndex < 7 }] call acrex_relay_fnc_setRelayActive } forEach _masts;
            call _fnc_reset;
            missionNamespace setVariable [_tx + "_running_count", 0];
            missionNamespace setVariable [_tx + "_best_signal", -992];
            autotest_directCalls = 0;
            private _far = (getPosASL acre_player) vectorAdd [1000, 0, 0];
            acrex_relay_rejected = ["", -1e6, 14, diag_tickTime - 50, _far, _far];
            private _sent = createHashMap;
            private _begin = diag_tickTime;
            while { diag_tickTime - _begin < 10 } do {
                (_holders select 1) setPosATL [8000, 6000 + 60 * (diag_tickTime - _begin), 0];
                _args call _fnc_ask;
                _sent set [acrex_relay_rejected select 1, true];
                uiSleep 0.05;
            };
            private _result = [autotest_directCalls, (count _sent) - 1];
            uiSleep 0.5;        // the last fake answer
            _result
        };
        acrex_relay_directSignalFunc = {
            if ((missionNamespace getVariable [autotest_directTx + "_running_count", 0]) <= 0) then {
                autotest_directCalls = autotest_directCalls + 1;
                missionNamespace setVariable [autotest_directTx + "_running_count", 1];
                [{
                    missionNamespace setVariable [autotest_directTx + "_best_signal", -150];
                    missionNamespace setVariable [autotest_directTx + "_running_count", 0];
                }, [], 0.3] call CBA_fnc_waitAndExecute;
            };
            [0, missionNamespace getVariable [autotest_directTx + "_best_signal", -992]]
        };
        acrex_relay_acreSignalFunc = acrex_relay_directSignalFunc;      // so it counts as ACRE2's own
        ([false] call _fnc_drive) params ["_directAlone"];
        ([true] call _fnc_drive) params ["_directWith", "_rejectedSent"];
        [format ["drive, only rejected relays: per minute %1 direct requests (without relays %2), %3 for rejected relays", 6 * _directWith, 6 * _directAlone, 6 * _rejectedSent]] call autotest_fnc_log;
        ["drive, only rejected relays: direct signal asked as often as without relays (at least 80 %)", _directWith >= 0.8 * _directAlone, [_directWith, _directAlone]] call autotest_fnc_check;
        acrex_relay_acreSignalFunc = _acreFunc2;
        (_holders select 1) setPosATL [8000, 6000, 0];
        uiSleep 0.5;
        [{ (acrex_relay_rejected select 0) isEqualTo "" }, 5] call autotest_fnc_waitFor;
        acrex_relay_rejected = ["", -1e6, 0, -1e6, [0, 0, 0], [0, 0, 0]];

        acre_sys_signal_signalModel = autotest_modelBefore;
        ["acrex_relay_set_maxRelays", autotest_maxRelaysBefore, 0, "server"] call CBA_settings_fnc_set;
        ["acrex_relay_set_loss", autotest_lossBefore, 0, "server"] call CBA_settings_fnc_set;
        acrex_relay_directSignalFunc = _directFunc;
        { [_x] call acrex_relay_fnc_removeRelay } forEach _masts;
        { deleteVehicle _x } forEach _objects;
        { player removeItem _x } forEach _radios;
        if (_addedBackpack) then { removeBackpack player };
        ["no relays left", [{ (call acrex_relay_fnc_getRelays) isEqualTo [] }, 5] call autotest_fnc_waitFor] call autotest_fnc_check;
    }, 300],

    ["A direct signal LOS Simple doesn't expect: asked for once a relay carries, the better one wins", {
        call autotest_relay_fnc_reset;
        ["acrex_relay_set_maxRelays", 1, 0, "server"] call CBA_settings_fnc_set;
        [{ round acrex_relay_set_maxRelays == 1 }, 5] call autotest_fnc_waitFor;
        acre_sys_signal_signalModel = 2;
        acrex_relay_trackRelayUse = true;
        private _before = [] call acre_api_fnc_getCurrentRadioList;
        for "_i" from 1 to 2 do { player addItemToBackpack "ACRE_PRC152" };
        private _fnc_new = { (([] call acre_api_fnc_getCurrentRadioList) - _this) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" } };
        [{ count ((_this select 0) call (_this select 1)) >= 2 }, 30, [_before, _fnc_new]] call autotest_fnc_waitFor;
        private _radios = _before call _fnc_new;
        ["two PRC-152", count _radios, 2] call autotest_fnc_checkEqual;
        if (count _radios < 2) exitWith {};
        _radios params ["_tx", "_rx"];
        private _objects = [];
        {
            _x params ["_radio", "_pos"];
            private _holder = objNull;
            isNil {
                _holder = createVehicle ["GroundWeaponHolder", _pos, [], 0, "CAN_COLLIDE"];
                _holder addItemCargoGlobal [_radio, 1];
                player removeItem _radio;
            };
            _objects pushBack _holder;
            [{ private _o = [_this select 0] call acre_sys_radio_fnc_getRadioObject; !isNil "_o" && { _o isEqualTo (_this select 1) } }, 20, [_radio, _holder]] call autotest_fnc_waitFor;
        } forEach [[_tx, [500, 4000, 0]], [_rx, [8000, 4000, 0]]];
        _objects params ["", "_rxHolder"];
        // close to the transmitter: in the middle no relay carried the call (run of 2026-12-17), LOS Simple gave it only 7 dB more than the direct way
        private _mast = createVehicle ["Land_TTowerSmall_1_F", [700, 4000, 0], [], 0, "CAN_COLLIDE"];
        _objects pushBack _mast;
        [_mast, [["height", 30], ["power", 5000]]] call acrex_relay_fnc_addRelay;
        private _frequency = ([_tx, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "frequencyTX";

        // so little power that LOS Simple just finds no direct contact, but a good one to the relay
        private _relay = (call acrex_relay_fnc_getRelays) select 0;
        private _fnc_end = { (([_this] call acrex_relay_fnc_getAntennas) select 0) params ["_antenna", "", "_pos", "_dir"]; [_pos, _dir, _antenna] };
        private _fnc_simple = {
            params ["_to"];
            private _dBm = -992;
            private _args = [format ["autotest_hidden_%1", diag_frameNo]] + (_tx call _fnc_end) + _to + [_frequency, 1, 1];
            private _until = diag_tickTime + 10;
            waitUntil { isNil { _dBm = _args call acrex_relay_fnc_calcLeg }; uiSleep 0.05; _dBm != -992 || { diag_tickTime > _until } };
            uiSleep 0.1;
            _dBm
        };
        private _toRelay = [[_relay] call acrex_relay_fnc_getRelayAntenna] call _fnc_simple;
        private _toReceiver = [_rx call _fnc_end] call _fnc_simple;
        private _min = ([_rx] call acrex_relay_fnc_getSensitivity) select 0;
        private _mW = 10 ^ ((_min - 2 - _toReceiver) / 10);
        [format ["LOS Simple at 1 mW: %1 dBm to the relay, %2 dBm direct, so %3 mW", _toRelay, _toReceiver, _mW]] call autotest_fnc_log;
        ["the relay is reached better", _toRelay > _toReceiver + 15, [_toRelay, _toReceiver]] call autotest_fnc_check;
        private _args = [_frequency, _mW, _rx, _tx];

        // ACRE2's direct function by hand: the answer (autotest_hiddenDbm) comes autotest_hiddenTime seconds after the request
        private _acreFunc = acrex_relay_acreSignalFunc;
        autotest_directTx = _tx;
        acrex_relay_directSignalFunc = {
            if ((missionNamespace getVariable [autotest_directTx + "_running_count", 0]) <= 0) then {
                autotest_directCalls = autotest_directCalls + 1;
                missionNamespace setVariable [autotest_directTx + "_running_count", 1];
                [{
                    missionNamespace setVariable [autotest_directTx + "_best_signal", autotest_hiddenDbm];
                    missionNamespace setVariable [autotest_directTx + "_running_count", 0];
                }, [], autotest_hiddenTime] call CBA_fnc_waitAndExecute;
            };
            [0, missionNamespace getVariable [autotest_directTx + "_best_signal", -992]]
        };
        acrex_relay_acreSignalFunc = acrex_relay_directSignalFunc;
        // asks for some seconds as ACRE2 does: [[quality, relay used, direct requests so far], ...]
        private _fnc_call = {
            params ["_seconds", ["_speed", 0], ["_block", false]];
            private _course = [];
            private _start = diag_tickTime;
            private _place = getPosATL _rxHolder;
            while { diag_tickTime - _start < _seconds } do {
                if (_speed > 0) then { _rxHolder setPosATL (_place vectorAdd [0, _speed * (diag_tickTime - _start), 0]) };
                // ACRE2 does one after the other: no leg gets an answer while the direct signal is being calculated
                if (_block) then {
                    private _busy = (missionNamespace getVariable [_tx + "_running_count", 0]) > 0;
                    isNil { { if !("_estimate_" in _x) then { _y set [2, _busy]; if (_busy) then { _y set [1, diag_tickTime] } } } forEach acrex_relay_legs };
                };
                private _answer = [];
                isNil { _answer = _args call acrex_relay_fnc_getSignal };
                _course pushBack [_answer select 0, acrex_relay_lastRelayUse getOrDefault [_tx + ">" + _rx, "?"], autotest_directCalls];
                uiSleep 0.2;
            };
            _course
        };
        private _fnc_fresh = {
            params ["_dBm", "_time"];
            [{ (values acrex_relay_legs) findIf { _x select 2 } == -1 }, 10] call autotest_fnc_waitFor;
            isNil { { _x call { { _this deleteAt _x } forEach (keys _this) } } forEach [acrex_relay_legs, acrex_relay_directQuality, acrex_relay_relayInUse, acrex_relay_noContact] };
            acrex_relay_rejected = ["", -1e6, 0, -1e6, [0, 0, 0], [0, 0, 0]];
            missionNamespace setVariable [_tx + "_running_count", 0];
            missionNamespace setVariable [_tx + "_best_signal", -992];
            autotest_directCalls = 0;
            autotest_hiddenDbm = _dBm;
            autotest_hiddenTime = _time;
            _rxHolder setPosATL [8000, 4000, 0];
            uiSleep 0.5;
        };
        private _fnc_gaps = { private _first = _this findIf { (_x select 0) > 0 }; if (_first == -1) exitWith { -1 }; { (_x select 0) <= 0 } count (_this select [_first]) };

        // a good one behind LOS Simple's back, 1 s to calculate
        [-60, 1] call _fnc_fresh;
        private _course = [5] call _fnc_call;
        private _first = (_course select { (_x select 0) > 0 }) param [0, [0, "", 0]];
        [format ["good direct signal: first %1, last %2", _first, _course select -1]] call autotest_fnc_log;
        ["good: the relay carries first, before the direct signal is asked", [(_first select 1) isEqualTo (_relay get "id"), _first select 2 <= 1], [true, true]] call autotest_fnc_checkEqual;
        ["good: no gap", _course call _fnc_gaps, 0] call autotest_fnc_checkEqual;
        ["good: then the direct signal, as it is better", [_course select -1 select 1, abs ((_course select -1 select 0) - ([-60, _rx] call acrex_relay_fnc_dbmToPx)) < 0.01], ["", true]] call autotest_fnc_checkEqual;

        // a dead one: once, and not again while nobody moves; again after 60 m, 10 s after the last time at the earliest
        [-150, 1] call _fnc_fresh;
        _course = [14] call _fnc_call;
        ["dead: asked once in 14 s", _course select -1 select 2, 1] call autotest_fnc_checkEqual;
        ["dead: no gap, over the relay", [_course call _fnc_gaps, _course select -1 select 1], [0, _relay get "id"]] call autotest_fnc_checkEqual;
        _rxHolder setPosATL [8000, 4060, 0];
        uiSleep 0.5;
        _course = [13] call _fnc_call;
        ["dead: once more after 60 m, not more often", _course select -1 select 2, 2] call autotest_fnc_checkEqual;
        ["dead: no gap after the move", _course call _fnc_gaps, 0] call autotest_fnc_checkEqual;

        // slow and moving: 14 s for one direct signal at 25 m/s, and the legs wait behind it as in ACRE2's extension
        [-150, 14] call _fnc_fresh;
        _course = [20, 25, true] call _fnc_call;
        private _lowest = selectMin ((_course select [(_course findIf { (_x select 0) > 0 }) max 0]) apply { _x select 0 });
        [format ["moving at 25 m/s: %1 direct requests, lowest quality %2", _course select -1 select 2, _lowest]] call autotest_fnc_log;
        ["moving: no gap", _course call _fnc_gaps, 0] call autotest_fnc_checkEqual;

        acrex_relay_directSignalFunc = _acreFunc;
        acrex_relay_acreSignalFunc = _acreFunc;
        uiSleep 1.5;
        { deleteVehicle _x } forEach _objects;
        { player removeItem _x } forEach _radios;
        call autotest_relay_fnc_reset;
    }, 150]
]
