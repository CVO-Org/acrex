/*
* Author: Zorn
* Suite: stationary Radio Station Racks (addon stations): the desk station. What every rack does is tested on plain boxes (suite racks);
* here what belongs to this housing: its config, the mount in its model, the vehicle antenna, 20 m of reach, the 3DEN attributes.
* Uses functions of the suites racks and relaySignal.
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* [["stations"]] spawn autotest_fnc_runAll;
*
* Public: No
*/

#define DESK "acrex_stations_desk_station"
#define CABINET "acrex_stations_cabinet"
#define PLACE [4600, 3000, 0]
#define EMPTY 0
#define MOUNTED 2
// [radio class, mount of the model, antenna of its ACRE2 rack]
#define RADIOS [["ACRE_PRC117F", "prc117f", "ACRE_270CM_VEH_BNC"], ["ACRE_PRC152", "prc152", "ACRE_270CM_VEH_BNC"], ["ACRE_PRC148", "prc148", "ACRE_270CM_VEH_BNC"], ["ACRE_PRC77", "prc77", "ACRE_AS1729_38"], ["ACRE_SEM70", "sem70", "ACRE_FA80_BNC"]]

// a desk station as a mission has it, with variables of its 3DEN attributes [[name, value], ...], ready within 10 s
autotest_stations_fnc_desk = {
    params [["_start", []], ["_class", DESK]];
    player setPosASL AGLToASL (PLACE vectorAdd [0, -2, 0]);
    private _desk = objNull;
    isNil {
        _desk = createVehicle [_class, PLACE, [], 0, "CAN_COLLIDE"];
        { _desk setVariable ["acrex_" + (_x select 0), _x select 1, true] } forEach _start;
    };
    private _ready = [{ [_this] call acrex_racks_fnc_isRack }, 10, _desk] call autotest_fnc_waitFor;
    if (!_ready) then { autotest_endSuite = "a desk station doesn't become a rack within 10 s" };
    _desk
};
autotest_stations_fnc_mounts = {
    params ["_desk"];
    ["empty", "prc77", "prc117f", "sem70", "prc152", "prc148"] select { _desk animationSourcePhase ("mount_1_" + _x) == 0 }
};
autotest_stations_fnc_relay = {
    params ["_desk"];
    ((call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _desk }) param [0, createHashMap]
};

[
    ["Config: in 3DEN and Zeus, the bare model isn't; actions and attributes", {
        private _cfg = configFile >> "CfgVehicles" >> DESK;
        ["placeable", [getNumber (_cfg >> "scope"), getNumber (_cfg >> "scopeCurator"), DESK in getArray (configFile >> "CfgPatches" >> "acrex_stations" >> "units")], [2, 2, true]] call autotest_fnc_checkEqual;
        private _bare = configFile >> "CfgVehicles" >> "acrex_housings_desk_station";
        ["the bare model is hidden", [getNumber (_bare >> "scope"), getNumber (_bare >> "scopeCurator")], [1, 1]] call autotest_fnc_checkEqual;
        ["preview picture", fileExists getText (_cfg >> "editorPreview"), getText (_cfg >> "editorPreview")] call autotest_fnc_check;
        private _main = _cfg >> "ACE_Actions" >> "ACE_MainActions";
        ["actions", ["acre_sys_rack_racks", "acrex_racks_connect", "acrex_racks_disconnect", "acrex_relay_checks"] select { !isClass (_main >> _x) }, []] call autotest_fnc_checkEqual;
        private _properties = ("true" configClasses (_cfg >> "Attributes")) apply { getText (_x >> "property") };
        ["attributes", ["acrex_housings_colour", "acrex_housings_wear", "acrex_racks_start_radio1", "acrex_racks_start_channel1", "acrex_racks_start_mode1", "acrex_racks_start_name", "acrex_racks_start_connect", "acrex_racks_start_preset", "acrex_relay_mode", "acrex_racks_start_speaker1", "acrex_racks_start_volume1", "acrex_racks_start_allow_ACRE_PRC117F", "acrex_racks_start_allow_ACRE_PRC152", "acrex_racks_start_allow_ACRE_PRC148", "acrex_racks_start_allow_ACRE_PRC77", "acrex_racks_start_allow_ACRE_SEM70"] - _properties, []] call autotest_fnc_checkEqual;
        ["without the model's own radio", "acrex_housings_radio_1" in _properties, false] call autotest_fnc_checkEqual;
        // the variables are the ones initHousing reads
        private _expressions = ("true" configClasses (_cfg >> "Attributes")) select { "acrex_racks_start_" in getText (_x >> "property") } apply { [getText (_x >> "property"), getText (_x >> "expression")] };
        ["each attribute sets the variable of its name", _expressions select { !((_x select 0) in (_x select 1)) }, []] call autotest_fnc_checkEqual;
        ["ACRE2 doesn't add its own action Racks", DESK in (missionNamespace getVariable ["acre_sys_rack_initializedVehicleClasses", []])] call autotest_fnc_check;
        ["one slot, 20 m of reach, the vehicle antenna", [getNumber (_cfg >> "acrex_racks_slots"), getNumber (_cfg >> "acrex_racks_reach"), getText (_cfg >> "acrex_racks_antenna")], [1, 20, "rack"]] call autotest_fnc_checkEqual;
    }],

    ["All five radios: mount and model, both antennas, used over the station, and out again", {
        private _acre = [{ ACRE_DATA_SYNCED && { !isNil "ACRE_SERVER_INIT" } && { ACRE_MAP_LOADED } }, 60] call autotest_fnc_waitFor;
        ["ACRE2 ready", _acre] call autotest_fnc_check;
        // also when no other suite ran before
        ["the player has an empty backpack", call autotest_racks_fnc_player] call autotest_fnc_check;
        call autotest_relay_fnc_reset;
        private _desk = [] call autotest_stations_fnc_desk;
        ["a rack with one empty slot, no relay", [[_desk] call acrex_racks_fnc_getRadios, count ([_desk] call autotest_stations_fnc_relay)], [[""], 0]] call autotest_fnc_checkEqual;
        ["it shows the empty slot", [{ ([_this] call autotest_stations_fnc_mounts) isEqualTo ["empty"] }, 3, _desk] call autotest_fnc_waitFor, [_desk] call autotest_stations_fnc_mounts] call autotest_fnc_check;
        {
            _x params ["_class", "_mount", "_rackAntenna"];
            private _radio = [_class] call autotest_racks_fnc_newRadio;
            [player, _desk, 0, _radio] call acrex_racks_fnc_mountRadioServer;
            [_class + ": mounted", [_desk, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
            [_class + ": its mount shows within 3 s", [{ ([_this select 0] call autotest_stations_fnc_mounts) isEqualTo [_this select 1] }, 3, [_desk, _mount]] call autotest_fnc_waitFor, [_desk] call autotest_stations_fnc_mounts] call autotest_fnc_check;
            [_class + ": its model is in the slot", isNull ((_desk getVariable ["acrex_housings_radioModels", createHashMap]) getOrDefault [1, objNull]), false] call autotest_fnc_checkEqual;
            // when a player talks, ACRE2 has both
            private _antennas = [];
            isNil { _antennas = ([_radio] call acre_sys_components_fnc_findAntenna) apply { _x select 0 } };
            // ACRE2 can name the rack's antenna twice, over both directions of the connection
            [format ["%1: antennas as ACRE2 finds them %2", _class, _antennas]] call autotest_fnc_log;
            _antennas = _antennas arrayIntersect _antennas;
            [_class + ": the vehicle antenna and its own", [count _antennas, _rackAntenna in _antennas, ([_radio] call acrex_racks_fnc_getOwnAntenna) in _antennas], [2, true, true]] call autotest_fnc_checkEqual;
            isNil { [_desk, player, _radio] call acre_sys_rack_fnc_startUsingMountedRadio };
            [_class + ": the player can use it", (ACRE_ACCESSIBLE_RACK_RADIOS findIf { _x == _radio }) != -1] call autotest_fnc_check;
            [player, _desk, 0, _radio] call acrex_racks_fnc_takeRadioServer;
            [_class + ": out again", [_desk, 0, EMPTY, 5] call autotest_racks_fnc_waitState] call autotest_fnc_check;
            [_class + ": empty slot, no model", [{ ([_this] call autotest_stations_fnc_mounts) isEqualTo ["empty"] && { isNull ((_this getVariable ["acrex_housings_radioModels", createHashMap]) getOrDefault [1, objNull]) } }, 3, _desk] call autotest_fnc_waitFor] call autotest_fnc_check;
            [{ _this in ((items player) apply { toLower _x }) }, 5, _radio] call autotest_fnc_waitFor;
            player removeItem _radio;
        } forEach RADIOS;
        deleteVehicle _desk;
    }, 150],

    ["As a relay: over the vehicle antenna, over a ground spike up to 20 m away", {
        // a suite that has ended early can have left some
        private _cablesBefore = count allMissionObjects "acre_sys_core_connectorHelper";
        private _desk = [] call autotest_stations_fnc_desk;
        private _radio = ["ACRE_PRC152"] call autotest_racks_fnc_newRadio;
        [player, _desk, 0, _radio] call acrex_racks_fnc_mountRadioServer;
        ["mounted", [_desk, 0, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        ["switched to Relay Mode", [player, _desk, 0, "relay"] call acrex_racks_fnc_switchModeServer] call autotest_fnc_check;
        private _relay = [_desk] call autotest_stations_fnc_relay;
        ["a relay that works within 5 s", [{ [_this, "", ""] call acrex_relay_fnc_isRelayUsable }, 5, _relay] call autotest_fnc_waitFor] call autotest_fnc_check;
        private _fnc_over = { private _wanted = _this; [{ (([_this select 0] call acrex_relay_fnc_getRelayAntenna) select 2) == (_this select 1) }, 5, [_relay, _wanted]] call autotest_fnc_waitFor };
        ["over the vehicle antenna", "ACRE_270CM_VEH_BNC" call _fnc_over, [_relay] call acrex_relay_fnc_getRelayAntenna] call autotest_fnc_check;

        private _far = createVehicle ["vhf30108Item", PLACE vectorAdd [22, 0, 0], [], 0, "CAN_COLLIDE"];
        ["22 m: too far", [[_desk] call acrex_racks_fnc_canConnect, [_desk, _far] call acrex_racks_fnc_connectServer], [false, false]] call autotest_fnc_checkEqual;
        deleteVehicle _far;
        // without a mast, on the same ground: it counts although its tip is a bit lower
        private _spike = createVehicle ["vhf30108spike", PLACE vectorAdd [18, 0, 0], [], 0, "CAN_COLLIDE"];
        ["18 m: connected", [_desk, _spike] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
        ["the relay uses the ground spike", "ACRE_243CM_VHF_TNC" call _fnc_over, [_relay] call acrex_relay_fnc_getRelayAntenna] call autotest_fnc_check;
        private _cable = _desk getVariable ["acrex_racks_cable", []];
        ["cable from the antenna point of the model", count _cable == 4 && { (getPosWorld (_cable select 2)) vectorDistance (_desk modelToWorldWorld (_desk selectionPosition ["antenna", "Memory"])) < 0.15 }, _cable] call autotest_fnc_check;
        uiSleep 4;
        ["still connected after 4 s", [_desk] call acrex_racks_fnc_getExternalAntenna, _spike] call autotest_fnc_checkEqual;

        private _findings = [_desk] call acrex_relay_fnc_getHardwareFindings;
        [format ["Check hardware: %1", _findings]] call autotest_fnc_log;
        ["Check hardware: all fine", _findings select { !(_x select 0) }, []] call autotest_fnc_checkEqual;

        // deleted with its radio
        deleteVehicle _desk;
        uiSleep 3;
        ["deleted: no rack, no relay, no cable left, the ground spike is free", [
            { isNull (_x getVariable ["acre_sys_rack_rackVehicle", objNull]) } count (nearestObjects [[-1000, -1000], ["ACRE_baseRack"], 1, true]),
            (call acrex_relay_fnc_getRelays) findIf { isNull (_x get "object") || { (_x get "object") isKindOf DESK } },
            (count allMissionObjects "acre_sys_core_connectorHelper") - _cablesBefore, [_spike] call acrex_racks_fnc_isAntennaFree
        ], [0, -1, 0, true]] call autotest_fnc_checkEqual;
        deleteVehicle _spike;
    }, 90],

    ["3DEN: allowed radios, all, some, none, together with the CBA setting", {
        private _classes = RADIOS apply { _x select 0 };
        private _fnc_takes = { params ["_desk"]; _classes select { [_desk, _x] call acrex_racks_fnc_isRadioAllowed } };
        private _desk = [] call autotest_stations_fnc_desk;
        ["nothing switched off: all five", [_desk] call _fnc_takes, _classes] call autotest_fnc_checkEqual;
        deleteVehicle _desk;
        uiSleep 0.5;
        _desk = [[["racks_start_allow_ACRE_PRC117F", false], ["racks_start_allow_ACRE_SEM70", false], ["racks_start_allow_ACRE_PRC152", true]]] call autotest_stations_fnc_desk;
        ["two switched off", [_desk] call _fnc_takes, ["ACRE_PRC152", "ACRE_PRC148", "ACRE_PRC77"]] call autotest_fnc_checkEqual;
        private _before = acrex_racks_set_allow_ACRE_PRC152;
        acrex_racks_set_allow_ACRE_PRC152 = false;
        ["the CBA setting takes away another one, but not for Zeus", [[_desk] call _fnc_takes, [_desk, "ACRE_PRC152", false] call acrex_racks_fnc_isRadioAllowed], [["ACRE_PRC148", "ACRE_PRC77"], true]] call autotest_fnc_checkEqual;
        acrex_racks_set_allow_ACRE_PRC152 = _before;
        deleteVehicle _desk;
        uiSleep 0.5;
        _desk = [_classes apply { ["racks_start_allow_" + _x, false] }] call autotest_stations_fnc_desk;
        ["all switched off: none", [_desk] call _fnc_takes, []] call autotest_fnc_checkEqual;
        deleteVehicle _desk;
    }, 60],

    ["3DEN: radio on its channel, Relay Mode, Tuned, name, connected to the nearest antenna", {
        private _near = createVehicle ["vhf30108Item", PLACE vectorAdd [15, 0, 0], [], 0, "CAN_COLLIDE"];
        private _other = createVehicle ["vhf30108Item", PLACE vectorAdd [-18, 0, 0], [], 0, "CAN_COLLIDE"];
        private _desk = [[["racks_start_radio1", "ACRE_PRC148"], ["racks_start_channel1", 3], ["racks_start_mode1", "relay"], ["racks_start_name", "Command post"], ["racks_start_connect", true], ["relay_mode", "tuned"], ["racks_start_speaker1", true], ["racks_start_volume1", 0.8]]] call autotest_stations_fnc_desk;
        ["connected at once, before its radio is there", [{ ([_this select 0] call acrex_racks_fnc_getExternalAntenna) isEqualTo (_this select 1) }, 5, [_desk, _near]] call autotest_fnc_waitFor] call autotest_fnc_check;
        private _ready = [{ private _radio = ([_this] call acrex_racks_fnc_getRadios) select 0; "_id_" in _radio && { ([_radio] call acre_api_fnc_getRadioChannel) == 3 } }, 60, _desk] call autotest_fnc_waitFor;
        ["its PRC-148 on channel 3 within 60 s", _ready, [_desk] call acrex_racks_fnc_getRadios] call autotest_fnc_check;
        private _relay = [_desk] call autotest_stations_fnc_relay;
        ["a relay by itself: Tuned, with its name, on", [_relay getOrDefault ["mode", ""], _relay getOrDefault ["name", ""], _relay getOrDefault ["active", false]], ["tuned", "Command post", true]] call autotest_fnc_checkEqual;
        ["it works over the ground spike", [{ [_this, "", ""] call acrex_relay_fnc_isRelayUsable && { (([_this] call acrex_relay_fnc_getRelayAntenna) select 2) == "ACRE_643CM_VHF_TNC" } }, 10, _relay] call autotest_fnc_waitFor] call autotest_fnc_check;
        private _radio = ([_desk] call acrex_racks_fnc_getRadios) select 0;
        ["its speaker is on at 80 %, but silent in Relay Mode", [[_desk] call acrex_racks_fnc_getSpeaker, _radio in acrex_racks_speakerRadios], [[true, 0.8], false]] call autotest_fnc_checkEqual;
        [_desk, 0, "operator"] call acrex_racks_fnc_setMode;
        private _position = [_radio, "getExternalAudioPosition"] call acre_sys_data_fnc_physicalEvent;
        ["in Radio Operator Mode it plays, from the speaker in the model", [[_radio, "isExternalAudio"] call acre_sys_data_fnc_dataEvent, _position distance (_desk modelToWorldWorld (_desk selectionPosition ["speaker", "Memory"])) < 0.05], [true, true], [_position, getPosASL _desk]] call autotest_fnc_checkEqual;
        [_desk, 0, "relay"] call acrex_racks_fnc_setMode;
        ["nobody can talk over it", [([_desk] call acrex_racks_fnc_getRadios) select 0] call autotest_racks_fnc_accessible, false] call autotest_fnc_checkEqual;
        { deleteVehicle _x } forEach [_desk, _near, _other];
        call autotest_relay_fnc_reset;
    }, 90],

    ["Cabinet: config, 1 to 5 slots, only Relay Mode, no speaker, nobody talks over it", {
        private _cfg = configFile >> "CfgVehicles" >> CABINET;
        ["placeable, the bare model isn't", [getNumber (_cfg >> "scope"), getNumber (_cfg >> "scopeCurator"), CABINET in getArray (configFile >> "CfgPatches" >> "acrex_stations" >> "units"), getNumber (configFile >> "CfgVehicles" >> "acrex_housings_cabinet" >> "scope")], [2, 2, true, 1]] call autotest_fnc_checkEqual;
        private _properties = ("true" configClasses (_cfg >> "Attributes")) apply { getText (_x >> "property") };
        ["attributes", (["acrex_housings_racks", "acrex_housings_mounting", "acrex_housings_colour", "acrex_housings_wear", "acrex_housings_open_door", "acrex_racks_start_radio5", "acrex_racks_start_channel5", "acrex_racks_start_name", "acrex_racks_start_connect", "acrex_relay_mode"] - _properties) + (_properties select { "start_mode" in _x || { "speaker" in _x || { "housings_radio" in _x } } }), []] call autotest_fnc_checkEqual;

        private _cabinet = [[], CABINET] call autotest_stations_fnc_desk;
        ["three slots, in Relay Mode, no speaker", [[_cabinet] call acrex_racks_fnc_getRadios, [_cabinet, 0] call acrex_racks_fnc_getMode, [_cabinet] call acrex_racks_fnc_getSpeaker], [["", "", ""], "relay", []]] call autotest_fnc_checkEqual;
        private _radio = ["ACRE_PRC77"] call autotest_racks_fnc_newRadio;
        [player, _cabinet, 2, _radio] call acrex_racks_fnc_mountRadioServer;
        ["a PRC-77 in slot 3", [_cabinet, 2, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        ["its mount and model in slot 3", [{ _this animationSourcePhase "mount_3_prc77" == 0 && { !isNull ((_this getVariable ["acrex_housings_radioModels", createHashMap]) getOrDefault [3, objNull]) } }, 3, _cabinet] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["nobody can use it", [_radio] call autotest_racks_fnc_accessible, false] call autotest_fnc_checkEqual;
        private _menu = [];
        isNil { _menu = ([_cabinet, player, 2] call acrex_racks_fnc_slotActions) apply { (_x select 0) select 0 } };
        ["menu: the radio, but no mode, speaker or use", [_menu isEqualTo [], _menu arrayIntersect ["acrex_racks_switchMode", "acrex_racks_speaker", "acrex_racks_speakerVolume", "acre_sys_rack_useMountedRadio"]], [false, []], _menu] call autotest_fnc_checkEqual;
        ["can't be switched to Radio Operator Mode", [player, _cabinet, 2, "operator"] call acrex_racks_fnc_switchModeServer, false] call autotest_fnc_checkEqual;
        private _relay = [_cabinet] call autotest_stations_fnc_relay;
        ["it relays over the radio's own antenna", [{ [_this, "", ""] call acrex_relay_fnc_isRelayUsable && { (([_this] call acrex_relay_fnc_getRelayAntenna) select 2) == "ACRE_AT271_38" } }, 10, _relay] call autotest_fnc_waitFor, [_relay] call acrex_relay_fnc_getRelayAntenna] call autotest_fnc_check;

        // the size, as Zeus changes it
        private _spike = createVehicle ["vhf30108Item", PLACE vectorAdd [8, 0, 0], [], 0, "CAN_COLLIDE"];
        ["connected", [_cabinet, _spike] call acrex_racks_fnc_connectServer] call autotest_fnc_check;
        private _fnc_size = { [count ([_cabinet] call acrex_racks_fnc_getRadios), [1, 2, 3, 4, 5] select { _cabinet animationSourcePhase format ["size_%1", _x] == 0 }] };
        private _fnc_cable = { private _cable = _cabinet getVariable ["acrex_racks_cable", []]; count _cable == 4 && { (getPosWorld (_cable select 2)) vectorDistance (_cabinet modelToWorldWorld (_cabinet selectionPosition [_this, "Memory"])) < 0.15 } };
        ["three slots high, cable from the roof", [call _fnc_size, "antenna_3" call _fnc_cable], [[3, [3]], true]] call autotest_fnc_checkEqual;
        ["slot 3 holds a radio: it can't get smaller", [[_cabinet, 2] call acrex_racks_fnc_resize, count ([_cabinet] call acrex_racks_fnc_getRadios)], [false, 3]] call autotest_fnc_checkEqual;
        ["not more than 5", [_cabinet, 6] call acrex_racks_fnc_resize, false] call autotest_fnc_checkEqual;
        ["five slots", [_cabinet, 5] call acrex_racks_fnc_resize] call autotest_fnc_check;
        uiSleep 0.5;
        ["five slots high, the radio stays, the cable comes from the higher roof", [call _fnc_size, ([_cabinet] call acrex_racks_fnc_getRadios) select 2, "antenna_5" call _fnc_cable, [_cabinet] call acrex_racks_fnc_getExternalAntenna], [[5, [5]], _radio, true, _spike]] call autotest_fnc_checkEqual;
        private _other = ["ACRE_PRC117F"] call autotest_racks_fnc_newRadio;
        [player, _cabinet, 4, _other] call acrex_racks_fnc_mountRadioServer;
        ["a PRC-117F in the new slot 5", [_cabinet, 4, MOUNTED, 10] call autotest_racks_fnc_waitState] call autotest_fnc_check;
        ["both relay", [{ count ([_this] call acrex_racks_fnc_getRelayRadios) == 2 }, 5, _cabinet] call autotest_fnc_waitFor] call autotest_fnc_check;
        { [player, _cabinet, _x select 0, _x select 1] call acrex_racks_fnc_takeRadioServer; [_cabinet, _x select 0, EMPTY, 5] call autotest_racks_fnc_waitState } forEach [[2, _radio], [4, _other]];
        ["empty: one slot", [_cabinet, 1] call acrex_racks_fnc_resize] call autotest_fnc_check;
        uiSleep 0.5;
        ["one slot high", [call _fnc_size, "antenna" call _fnc_cable], [[1, [1]], true]] call autotest_fnc_checkEqual;
        private _keys = ([_cabinet] call acrex_racks_fnc_getEditLines) apply { _x select 0 };
        ["Zeus: the number of slots, no mode and no speaker", _keys, ["radio", "channel", "slots", "name", "antenna", "relayForwarding"]] call autotest_fnc_checkEqual;
        { deleteVehicle _x } forEach [_cabinet, _spike];
        uiSleep 1;
        { player removeItem _x } forEach [_radio, _other];
    }, 120],

    ["Cabinet from 3DEN: five slots, two radios on their channels, hanging on its post", {
        private _cabinet = [[["racks_start_slots", 5], ["racks_start_radio1", "ACRE_PRC152"], ["racks_start_channel1", 4], ["racks_start_radio5", "ACRE_PRC148"], ["racks_start_channel5", 2], ["racks_start_name", "Hill 214"]], CABINET] call autotest_stations_fnc_desk;
        [_cabinet, "post"] call acrex_housings_fnc_setMounting;
        private _ready = [{ private _radios = [_this] call acrex_racks_fnc_getRadios; "_id_" in (_radios select 0) && { "_id_" in (_radios select 4) && { ([_radios select 0, _radios select 4] apply { [_x] call acre_api_fnc_getRadioChannel }) isEqualTo [4, 2] } } }, 90, _cabinet] call autotest_fnc_waitFor;
        ["both radios on their channels within 90 s", _ready, [_cabinet] call acrex_racks_fnc_getRadios] call autotest_fnc_check;
        private _relay = [_cabinet] call autotest_stations_fnc_relay;
        ["a relay by itself, with its name", [_relay getOrDefault ["active", false], _relay getOrDefault ["name", ""], count ([_cabinet] call acrex_racks_fnc_getRelayRadios)], [true, "Hill 214", 2]] call autotest_fnc_checkEqual;
        private _socket = [_cabinet] call acrex_racks_fnc_getSocket;
        private _roof = (boundingBoxReal _cabinet) select 1;
        [format ["socket on the post %1, highest point of the model %2", _socket, _roof]] call autotest_fnc_log;
        private _high = _socket select 2;
        [_cabinet, "ground"] call acrex_housings_fnc_setMounting;
        uiSleep 0.3;
        ["on its post the socket is 85 cm higher", abs (_high - (([_cabinet] call acrex_racks_fnc_getSocket) select 2) - 0.85) < 0.02, [_high, [_cabinet] call acrex_racks_fnc_getSocket]] call autotest_fnc_check;
        deleteVehicle _cabinet;
        call autotest_relay_fnc_reset;
    }, 120]
]
