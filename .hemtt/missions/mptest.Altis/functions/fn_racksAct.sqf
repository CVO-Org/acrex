/*
* Author: Zorn
* What a player does at a Radio Station Rack (addon racks): one step on a client (scheduled, called by
* mptest_fnc_scenarioClient for mptest_fnc_scenarioRacks). "state", "relay" and "look" are also called on the server.
*
* Arguments:
* 0: "setUp", "state", "relay", "look", "use", "uses", "checks", "paint", "cabinet", "towerAntenna", "connectTo", "strayModels", "speaker", "setSpeaker", "zeusSend", "zeusOpen", "zeusClose", "channel", "switchMode", "holds", "newRadio", "mountAt", "takeAt" or "clear" <STRING>
* 1...: see there
*
* Return Value:
* Depends on the step <ARRAY>
*
* Example:
* ["holds"] call mptest_fnc_racksAct
*
* Public: No
*/

params ["_step", ["_a", objNull], ["_b", objNull], ["_c", objNull], ["_d", objNull]];

// only radios that fit a rack: the AN/PRC-343 stays with the player all the time
private _fnc_holds = { ((items player) apply { toLower _x }) select { "_id_" in _x && { ([_x] call acrex_racks_fnc_getRadioClass) isNotEqualTo "" } } };

switch ( _step ) do {
    // -> [ready, backpack, items]. An empty large backpack whatever the player had, no radio but an AN/PRC-343
    case "setUp": {
        { player removeItem _x } forEach (call _fnc_holds);
        removeBackpackGlobal player;
        player addBackpackGlobal "B_Carryall_mcamo";
        clearAllItemsFromBackpack player;
        if ( items player findIf { (toLower _x) find "acre_prc343" == 0 } == -1 ) then { player addItemToBackpack "ACRE_PRC343" };
        private _end = diag_tickTime + 20;
        waitUntil { uiSleep 0.2; items player findIf { (toLower _x) find "acre_prc343_id_" == 0 } != -1 || { diag_tickTime > _end } };
        [items player findIf { (toLower _x) find "acre_prc343_id_" == 0 } != -1 && { (call _fnc_holds) isEqualTo [] } && { player canAddItemToBackpack "ACRE_PRC117F" }, backpack player, items player]
    };

    // object -> what this machine knows: [slots, ACRE2 racks, radios in them, their power sources, their antennas (clients)]
    case "state": {
        private _state = [];
        isNil {
            private _racks = [_a] call acre_sys_rack_fnc_getVehicleRacks;
            private _radios = _racks apply { toLower ([_x] call acre_sys_rack_fnc_getMountedRadio) };
            private _power = _radios apply {
                private _data = acre_sys_data_radioData getVariable _x;
                if ( isNil "_data" ) then { "unknown" } else { _data getVariable ["powerSource", "BAT"] }
            };
            private _antennas = if ( hasInterface ) then { _radios apply { if ( "_id_" in _x ) then { ([_x] call acre_sys_components_fnc_findAntenna) apply { _x select 0 } } else { [] } } } else { [] };
            _state = [_a getVariable ["acrex_racks_slots", []], +_racks, _radios, _power, _antennas];
        };
        _state
    };

    // object, frequency in MHz -> what this machine knows about it as a relay: [on, radios in Relay Mode, the one that forwards the
    // frequency ("none" without), its antenna, position ASL of the tip, works, m away (clients), dBm the player's own radio gets
    // from it there (clients, -992 without an answer within 10 s)]
    case "relay": {
        private _relay = ((call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _a }) param [0, createHashMap];
        if ( count _relay == 0 ) exitWith { [false, [], "none", "", [0, 0, 0], false, -1, -992] };
        private _answer = [];
        private _radio = "none";
        isNil {
            private _forward = [_relay, _b, "", ""] call acrex_relay_fnc_getForwardRadio;
            if ( !isNil "_forward" ) then { _radio = _forward };
            ([_relay, _radio] call acrex_relay_fnc_getRelayAntenna) params ["_tip", "", "_antenna"];
            _answer = [_relay get "active", [_relay] call acrex_relay_fnc_getRelayRadios, _radio, _antenna, _tip, [_relay, "", ""] call acrex_relay_fnc_isRelayUsable];
        };
        private _dBm = -992;
        private _distance = -1;
        if ( hasInterface ) then {
            _distance = round (player distance _a);
            if ( _radio isNotEqualTo "none" ) then {
                private _id = format ["mptest_rackRelay_%1", diag_frameNo];
                private _end = diag_tickTime + 10;
                waitUntil {
                    isNil {
                        ([_relay, _radio] call acrex_relay_fnc_getRelayAntenna) params ["_tip", "_dir", "_antenna"];
                        _dBm = [_id, _tip, _dir, _antenna, eyePos player, vectorDir player, "ACRE_100CM_VHF_TNC", _b, 5000, 1] call acrex_relay_fnc_calcLeg;
                    };
                    uiSleep 0.1;
                    _dBm != -992 || { diag_tickTime > _end }
                };
            };
        };
        _answer + [_distance, _dBm]
    };

    // housing -> [mounts shown in slot 1, its radio model is there]
    case "look": {
        [
            ["empty", "prc77", "prc117f", "sem70", "prc152", "prc148"] select { _a animationSourcePhase ("mount_1_" + _x) == 0 },
            !isNull ((_a getVariable ["acrex_housings_radioModels", createHashMap]) getOrDefault [1, objNull])
        ]
    };
    // cabinet -> [size shown, size this machine knows, its slots, radio model in slot 5]
    case "cabinet": {
        [
            [1, 2, 3, 4, 5] select { _a animationSourcePhase format ["size_%1", _x] == 0 },
            _a getVariable ["acrex_housings_racks", 0],
            count ([_a] call acrex_racks_fnc_getRadios),
            !isNull ((_a getVariable ["acrex_housings_radioModels", createHashMap]) getOrDefault [5, objNull])
        ]
    };
    // rack, position ASL -> [connected to an external antenna, ACRE2 has an antenna of its radio there]
    case "towerAntenna": {
        private _antennas = [];
        private _radio = ([_a] call acrex_racks_fnc_getRadios) param [0, ""];
        isNil { if ( _radio isNotEqualTo "" ) then { _antennas = [_radio] call acre_sys_components_fnc_findAntenna } };
        [!isNull ([_a] call acrex_racks_fnc_getExternalAntenna), _antennas findIf { (_x select 2) vectorDistance _b < 0.1 } != -1]
    };
    // rack, antenna: as the menu does -> []
    case "connectTo": { ["acrex_racks_connect", [_a, _b, player]] call CBA_fnc_serverEvent; [true] };
    // housing -> [its first texture on this machine]
    case "paint": { [toLower ((getObjectTextures _a) param [0, ""])] };
    // -> [radio models near the player that hang on nothing any more]
    case "strayModels": { [{ !isNil { _x getVariable "acrex_housings_place" } && { isNull attachedTo _x } } count (nearestObjects [player, [], 30, true])] };
    // object, radio: uses it as the menu does, then for 2.5 s -> [still in use]
    case "use": {
        isNil { if ( [_b, player] call acre_sys_rack_fnc_isRadioAccessible ) then { [_a, player, _b] call acre_sys_rack_fnc_startUsingMountedRadio } };
        uiSleep 2.5;
        [(ACRE_ACCESSIBLE_RACK_RADIOS + ACRE_HEARABLE_RACK_RADIOS) findIf { _x == _b } != -1]
    };
    case "uses": { [(ACRE_ACCESSIBLE_RACK_RADIOS + ACRE_HEARABLE_RACK_RADIOS) findIf { _x == _a } != -1] };
    // object, or a player for the own PRC-152 -> [findings of Check hardware, of the direct check, of the chained one, seconds]
    case "checks": {
        if ( _a isEqualTo player ) then {
            { if ( ([_x] call acre_api_fnc_getBaseRadio) isEqualTo "ACRE_PRC152" ) exitWith { [_x] call acre_api_fnc_setCurrentRadio } } forEach ([] call acre_api_fnc_getCurrentRadioList);
            uiSleep 0.5;
        };
        private _start = diag_tickTime;
        private _check = [_a] call acrex_relay_fnc_startNetworkCheck;
        waitUntil { private _done = false; isNil { _done = [_check] call acrex_relay_fnc_runNetworkCheck }; uiSleep 0.05; _done };
        [[_a] call acrex_relay_fnc_getHardwareFindings, [_check, false] call acrex_relay_fnc_getNetworkFindings, [_check, true] call acrex_relay_fnc_getNetworkFindings, round (diag_tickTime - _start)]
    };

    // radio -> what ACRE2 is told on this machine: [on a speaker, volume ^ 3 in percent]
    case "speaker": {
        private _answer = [];
        isNil { _answer = [[_a, "isExternalAudio"] call acre_sys_data_fnc_dataEvent, round (100 * ([_a, "getVolume"] call acre_sys_data_fnc_dataEvent))] };
        _answer
    };
    // object, slot, on or volume: as the menu does -> []
    case "setSpeaker": { ["acrex_racks_speakerRequest", [player, _a, _b, _c]] call CBA_fnc_serverEvent; [true] };

    // object, changes: what the window of the Zeus module sends -> []
    case "zeusSend": { ["acrex_racks_edit", [player, _a, _b]] call CBA_fnc_serverEvent; [true] };
    // object -> opens the window [opened, values it shows]
    case "zeusOpen": {
        private _answer = [];
        isNil { _answer = [[_a] call acrex_racks_fnc_openEdit, ((uiNamespace getVariable ["acrex_racks_editDisplay", displayNull]) getVariable ["acrex_racks_lines", []]) apply { _x select 4 }] };
        _answer
    };
    // [[key, slot, value], ...]: sets them in the open window and presses OK -> [window was open]
    case "zeusClose": {
        private _open = false;
        isNil {
            private _display = uiNamespace getVariable ["acrex_racks_editDisplay", displayNull];
            _open = !isNull _display;
            private _lines = _display getVariable ["acrex_racks_lines", []];
            private _controls = _display getVariable ["acrex_racks_controls", []];
            {
                _x params ["_key", "_slot", "_value"];
                private _index = _lines findIf { (_x select 0) isEqualTo _key && { (_x select 1) == _slot } };
                if ( _index == -1 ) then { continue };
                private _options = (_lines select _index) select 3;
                if ( _options isEqualTo [] ) then { (_controls select _index) ctrlSetText _value } else { (_controls select _index) lbSetCurSel (_options findIf { (_x select 0) isEqualTo _value }) };
            } forEach _a;
            _display closeDisplay 1;
        };
        [_open]
    };
    // radio -> [channel on this machine]
    case "channel": { private _channel = -1; isNil { _channel = [_a] call acre_api_fnc_getRadioChannel }; [_channel] };

    // object, slot, mode: as the menu does -> []
    case "switchMode": { ["acrex_racks_switchMode", [player, _a, _b, _c]] call CBA_fnc_serverEvent; [true] };

    // -> [IDs of the radios this player carries]
    case "holds": { [call _fnc_holds] };

    // radio class -> [ID of a new one]
    case "newRadio": {
        private _old = call _fnc_holds;
        private _new = [];
        player addItemToBackpack _a;
        private _start = toLower _a + "_id_";
        private _end = diag_tickTime + 20;
        waitUntil { uiSleep 0.1; _new = ((call _fnc_holds) - _old) select { _x find _start == 0 }; _new isNotEqualTo [] || { diag_tickTime > _end } };
        [_new param [0, ""]]
    };

    // object, slot, radio, server time: asks for it at that time, whatever the other player does -> [time]
    case "mountAt": {
        waitUntil { serverTime >= _d };
        isNil { [player, _a, _b, _c] call acrex_racks_fnc_mountRadio };
        [serverTime]
    };
    case "takeAt": {
        waitUntil { serverTime >= _d };
        isNil { [player, _a, _b, _c] call acrex_racks_fnc_takeRadio };
        [serverTime]
    };

    // all radios that fit a rack away
    case "clear": {
        { if ( ([_x] call acrex_racks_fnc_getRadioClass) isNotEqualTo "" ) then { player removeItem _x } } forEach (call _fnc_holds);
        [true]
    };

    default { [] };
}
