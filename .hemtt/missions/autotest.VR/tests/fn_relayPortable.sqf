/*
* Author: Zorn
* Suite: the portable relay case (addon relay_portable).
* Sets a case up like the self action does (deployServer), mounts a PRC-152 through ACRE2's rack function, connects
* the case to a ground spike with mast and checks that the relay then uses the ground spike's antenna. Then the ways
* the connection ends (disconnect, ground spike too far, radio taken out, case destroyed) and packing up.
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* [["relayPortable"]] spawn autotest_fnc_runAll;
*
* Public: No
*/

#define ORIGIN [4600, 2600, 0]
#define COLOURS ["sand", "olive", "black"]

// globals: the tests run later, from autotest_fnc_runAll, where this file's local variables are gone
autotest_relayPortable_fnc_relay = {
    params ["_case"];
    (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _case } param [0, createHashMap]
};

autotest_relayPortable_fnc_rack = {
    params ["_case", "_base"];
    ([_case] call acre_sys_rack_fnc_getVehicleRacks) select { toLower ([_x] call acre_sys_rack_fnc_getRackBaseClassname) == toLower _base } param [0, ""]
};

[
    ["Config: case items and deployed cases", {
        params ["_ctx"];
        {
            private _item = "acrex_relay_portable_case_" + _x;
            private _deployed = "acrex_relay_portable_deployed_" + _x;
            private _itemCfg = configFile >> "CfgWeapons" >> _item;
            private _cfg = configFile >> "CfgVehicles" >> _deployed;
            [_item + " exists, scope 2", [isClass _itemCfg, getNumber (_itemCfg >> "scope")], [true, 2]] call autotest_fnc_checkEqual;
            [_item + " mass 180 (Kitbag yes, Assault Pack no)", getNumber (_itemCfg >> "ItemInfo" >> "mass"), 180] call autotest_fnc_checkEqual;
            [_item + " -> " + _deployed, getText (_itemCfg >> "acrex_relay_portable_deployed"), _deployed] call autotest_fnc_checkEqual;
            [_deployed + " -> " + _item, getText (_cfg >> "acrex_relay_portable_item"), _item] call autotest_fnc_checkEqual;
            [_deployed + " scope / scopeCurator", [getNumber (_cfg >> "scope"), getNumber (_cfg >> "scopeCurator")], [2, 2]] call autotest_fnc_checkEqual;
            [_deployed + " no inventory", getNumber (_cfg >> "maximumLoad"), 0] call autotest_fnc_checkEqual;
            [_deployed + " case actions",
                ["acrex_relay_check", "acrex_relay_portable_connect", "acrex_relay_portable_disconnect",
                 "acrex_relay_portable_pack"]
                select { !isClass (_cfg >> "ACE_Actions" >> "ACE_MainActions" >> _x) }, []] call autotest_fnc_checkEqual;
        } forEach COLOURS;
        ["self action Deploy", isClass (configFile >> "CfgVehicles" >> "CAManBase" >> "ACE_SelfActions" >> "ACE_Equipment" >> "acrex_relay_portable_deploy")] call autotest_fnc_check;
        ["deployed cases in CfgPatches units[] (Zeus)", (COLOURS apply { "acrex_relay_portable_deployed_" + _x }) - getArray (configFile >> "CfgPatches" >> "acrex_relay_portable" >> "units"), []] call autotest_fnc_checkEqual;
    }],

    ["Deploy: only with a case, on foot, on land", {
        params ["_ctx"];
        player setPosASL AGLToASL ORIGIN;
        while { "acrex_relay_portable_case_sand" in items player } do { player removeItem "acrex_relay_portable_case_sand" };
        ["no case: cannot deploy", [player] call acrex_relay_portable_fnc_canDeploy, false] call autotest_fnc_checkEqual;
        if (isNull unitBackpack player) then { player addBackpack "B_Kitbag_rgr" };
        player addItemToBackpack "acrex_relay_portable_case_sand";
        ["case in the backpack", "acrex_relay_portable_case_sand" in items player] call autotest_fnc_check;
        ["with a case: can deploy", [player] call acrex_relay_portable_fnc_canDeploy] call autotest_fnc_check;
        private _children = [player] call acrex_relay_portable_fnc_deploy;
        ["one deploy child per carried case type", count _children, 1] call autotest_fnc_checkEqual;
    }],

    ["Deployed case becomes a ground spike relay with three empty racks", {
        params ["_ctx"];
        private _pos = AGLToASL (ORIGIN vectorAdd [3, 0, 0]);
        private _case = [player, "acrex_relay_portable_deployed_sand", _pos, 90] call acrex_relay_portable_fnc_deployServer;
        _ctx set ["case", _case];
        ["case created", !isNull _case] call autotest_fnc_check;
        ["case is on the ground", abs (((getPosATL _case) select 2)) < 0.3, getPosATL _case] call autotest_fnc_check;

        private _listed = [{ ((call acrex_relay_fnc_getRelays) findIf { (_x get "object") isEqualTo _this }) != -1 }, 5, _case] call autotest_fnc_waitFor;
        ["in the relay list within 5 s", _listed] call autotest_fnc_check;
        private _relay = [_case] call autotest_relayPortable_fnc_relay;
        ["relay setting groundSpike", _relay getOrDefault ["groundSpike", false]] call autotest_fnc_check;
        ["case in the server's case list", _case in acrex_relay_portable_cases] call autotest_fnc_check;

        private _racks = [{ count ([_this] call acre_sys_rack_fnc_getVehicleRacks) >= 3 }, 60, _case] call autotest_fnc_waitFor;
        private _rackIds = [_case] call acre_sys_rack_fnc_getVehicleRacks;
        ["three racks within 60 s", _racks, _rackIds] call autotest_fnc_check;
        ["rack types", (_rackIds apply { toLower ([_x] call acre_sys_rack_fnc_getRackBaseClassname) }) - ["acre_vrc103", "acre_vrc110", "acre_vrc111"], []] call autotest_fnc_checkEqual;
        ["racks are empty", [_case] call acrex_relay_portable_fnc_getCaseRadio, []] call autotest_fnc_checkEqual;
        ["no radio: relay does not work", [_relay, "", ""] call acrex_relay_fnc_isRelayUsable, false] call autotest_fnc_checkEqual;
        ["findings: no radio, no antenna, not working", [0, 1, 2, 3] apply { [_case, _x] call acrex_relay_fnc_getRelayFindings }, [
            [false, localize "STR_acrex_relay_finding_noRadio"], [false, localize "STR_acrex_relay_finding_radioPowerNone"],
            [false, localize "STR_acrex_relay_finding_noAntenna"], [false, localize "STR_acrex_relay_finding_notWorking"]
        ]] call autotest_fnc_checkEqual;
    }, 90],

    ["Mount a PRC-152: it goes into the VRC-110 rack only", {
        params ["_ctx"];
        private _case = _ctx get "case";
        private _ready = [{ ACRE_DATA_SYNCED && { !isNil "ACRE_SERVER_INIT" } && { ACRE_MAP_LOADED } }, 60] call autotest_fnc_waitFor;
        ["ACRE2 ready", _ready] call autotest_fnc_check;
        // ACRE2's radio list throws script errors while the player has no active radio (sys_data fnc_getPlayerRadioList)
        private _before = if (isNil "ACRE_ACTIVE_RADIO") then { [] } else { [] call acre_api_fnc_getCurrentRadioList };
        // two: the player keeps one when the other goes into the rack
        for "_i" from 1 to 2 do { player addItemToBackpack "ACRE_PRC152" };
        [{ !isNil "ACRE_ACTIVE_RADIO" && { count ((([] call acre_api_fnc_getCurrentRadioList) - _this) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" }) >= 2 } }, 30, _before] call autotest_fnc_waitFor;
        private _radio = (([] call acre_api_fnc_getCurrentRadioList) - _before) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" } param [0, ""];
        ["PRC-152 has an ID", _radio isNotEqualTo "", _radio] call autotest_fnc_check;
        _ctx set ["radio", _radio];

        private _vrc103 = [_case, "ACRE_VRC103"] call autotest_relayPortable_fnc_rack;
        private _vrc110 = [_case, "ACRE_VRC110"] call autotest_relayPortable_fnc_rack;
        _ctx set ["rack", _vrc110];
        ["VRC-103 does not take a PRC-152", [_vrc103, "mountableRadio", _radio] call acre_sys_data_fnc_dataEvent, false] call autotest_fnc_checkEqual;
        ["VRC-110 takes a PRC-152", [_vrc110, "mountableRadio", _radio] call acre_sys_data_fnc_dataEvent, true] call autotest_fnc_checkEqual;

        [_vrc110, _radio, player] call acre_sys_rack_fnc_mountRadio;
        private _mounted = [{ ([_this select 0] call acrex_relay_portable_fnc_getCaseRadio) isEqualTo [_this select 1] }, 10, [_case, _radio]] call autotest_fnc_waitFor;
        ["radio mounted in the case within 10 s", _mounted, [_case] call acrex_relay_portable_fnc_getCaseRadio] call autotest_fnc_check;
        private _left = [{ !(_this in ([] call acre_api_fnc_getCurrentRadioList)) }, 5, _radio] call autotest_fnc_waitFor;
        ["radio left the player's inventory within 5 s", _left] call autotest_fnc_check;
        // the relay's radio list is cached for 1 s (acrex_relay_fnc_getRelayRadios)
        private _relayRadio = [{ ([[_this select 0] call autotest_relayPortable_fnc_relay] call acrex_relay_fnc_getRelayRadios) isEqualTo [toLower (_this select 1)] }, 3, [_case, _radio]] call autotest_fnc_waitFor;
        ["relay radio = mounted radio within 3 s", _relayRadio] call autotest_fnc_check;
        ["no ground spike yet: relay does not work", [[_case] call autotest_relayPortable_fnc_relay, "", ""] call acrex_relay_fnc_isRelayUsable, false] call autotest_fnc_checkEqual;
        ["no ground spike near: cannot connect", [_case] call acrex_relay_portable_fnc_canConnect, false] call autotest_fnc_checkEqual;
    }, 60],

    ["Connect to a ground spike with mast: the relay uses its antenna", {
        params ["_ctx"];
        private _case = _ctx get "case";
        private _radio = _ctx get "radio";
        private _gsa = createVehicle ["vhf30108Item", ASLToATL (getPosASL _case vectorAdd [4, 0, 0]), [], 0, "CAN_COLLIDE"];
        _ctx set ["gsa", _gsa];
        ["ground spike near: can connect", [_case] call acrex_relay_portable_fnc_canConnect] call autotest_fnc_check;
        ["connectServer", [_case, _gsa] call acrex_relay_portable_fnc_connectServer] call autotest_fnc_check;
        ["case's ground spike", [_case] call acrex_relay_portable_fnc_getCaseGroundSpike, _gsa] call autotest_fnc_checkEqual;
        ["ground spike marked as connected (ACRE2)", _gsa getVariable ["acre_sys_gsa_connectedRadio", ""], _radio] call autotest_fnc_checkEqual;
        private _cable = _case getVariable ["acrex_relay_portable_cable", []];
        ["cable laid", count _cable == 4 && { !isNull (_cable select 0) }, _cable] call autotest_fnc_check;
        ["second connect refused", [_case, _gsa] call acrex_relay_portable_fnc_connectServer, false] call autotest_fnc_checkEqual;

        private _relay = [_case] call autotest_relayPortable_fnc_relay;
        private _works = [{ [_this, "", ""] call acrex_relay_fnc_isRelayUsable }, 5, _relay] call autotest_fnc_waitFor;
        ["relay works within 5 s", _works] call autotest_fnc_check;
        ([_relay] call acrex_relay_fnc_getRelayAntenna) params ["_antennaPos", "", "_antenna"];
        ["relay antenna: ground spike with mast", _antenna, "ACRE_643CM_VHF_TNC"] call autotest_fnc_checkEqual;
        private _expected = (getPosASL _gsa) vectorAdd (vectorUp _gsa vectorMultiply 6.43);
        ["relay antenna 6.43 m above the ground spike", (_antennaPos distance _expected) < 0.01, [_antennaPos, _expected]] call autotest_fnc_check;
        ["findings: all fine", [0, 1, 2, 3] apply { ([_case, _x] call acrex_relay_fnc_getRelayFindings) select 0 }, [true, true, true, true]] call autotest_fnc_checkEqual;
        private _state = [_case] call acrex_relay_fnc_getRelayStatus;
        ["getRelayStatus: active, works, antenna, height", ["active", "works", "antenna", "height"] apply { _state get _x }, [true, true, "ACRE_643CM_VHF_TNC", 6.43]] call autotest_fnc_checkEqual;
        ["getRelayStatus: radio and ground spike", [_state get "radio", _state get "groundSpike"],
            [([_case] call acrex_relay_portable_fnc_getCaseRadio) select 0, [_case] call acrex_relay_portable_fnc_getCaseGroundSpike]] call autotest_fnc_checkEqual;
        ["getRelayStatus: empty for an object that is no relay", count ([player] call acrex_relay_fnc_getRelayStatus), 0] call autotest_fnc_checkEqual;
    }, 30],

    ["Connection ends: disconnect, ground spike too far", {
        params ["_ctx"];
        private _case = _ctx get "case";
        private _gsa = _ctx get "gsa";
        private _relay = [_case] call autotest_relayPortable_fnc_relay;

        [_case] call acrex_relay_portable_fnc_disconnectServer;
        ["disconnect: ground spike free", _gsa getVariable ["acre_sys_gsa_connectedRadio", ""], ""] call autotest_fnc_checkEqual;
        ["disconnect: cable gone", _case getVariable ["acrex_relay_portable_cable", []], []] call autotest_fnc_checkEqual;
        ["disconnect: relay does not work", [_relay, "", ""] call acrex_relay_fnc_isRelayUsable, false] call autotest_fnc_checkEqual;

        ["connect again", [_case, _gsa] call acrex_relay_portable_fnc_connectServer] call autotest_fnc_check;
        _gsa setPosASL ((getPosASL _case) vectorAdd [20, 0, 0]);
        private _dropped = [{ (_this select 1) getVariable ["acre_sys_gsa_connectedRadio", ""] isEqualTo "" && { ((_this select 0) getVariable ["acrex_relay_portable_cable", []]) isEqualTo [] } }, 6, [_case, _gsa]] call autotest_fnc_waitFor;
        ["20 m away: connection and cable gone within 6 s", _dropped] call autotest_fnc_check;
        ["too far: cannot connect", [_case] call acrex_relay_portable_fnc_canConnect, false] call autotest_fnc_checkEqual;
        _gsa setPosASL ((getPosASL _case) vectorAdd [4, 0, 0]);
    }, 30],

    ["Connection ends when the radio is taken out; packing needs an empty rack", {
        params ["_ctx"];
        private _case = _ctx get "case";
        private _gsa = _ctx get "gsa";
        private _radio = _ctx get "radio";
        ["connect again", [_case, _gsa] call acrex_relay_portable_fnc_connectServer] call autotest_fnc_check;
        ["pack refused with a radio inside", [player, _case] call acrex_relay_portable_fnc_packServer, false] call autotest_fnc_checkEqual;

        [_ctx get "rack", player] call acre_sys_rack_fnc_unmountRadio;
        private _back = [{ _this in ([] call acre_api_fnc_getCurrentRadioList) }, 10, _radio] call autotest_fnc_waitFor;
        ["radio back with the player", _back] call autotest_fnc_check;
        private _freed = [{ (_this select 1) getVariable ["acre_sys_gsa_connectedRadio", ""] isEqualTo "" && { ((_this select 0) getVariable ["acrex_relay_portable_cable", []]) isEqualTo [] } }, 5, [_case, _gsa]] call autotest_fnc_waitFor;
        ["ground spike freed and cable gone within 5 s", _freed] call autotest_fnc_check;
        private _state = [_radio, "getState", "externalAntennaConnected"] call acre_sys_data_fnc_dataEvent;
        ["player's radio has its own antenna again", _state param [0, true], false] call autotest_fnc_checkEqual;

        while { "acrex_relay_portable_case_sand" in items player } do { player removeItem "acrex_relay_portable_case_sand" };
        ["pack", [player, _case] call acrex_relay_portable_fnc_packServer] call autotest_fnc_check;
        private _gone = [{ isNull (_this select 0) && { "acrex_relay_portable_case_sand" in items player } }, 5, [_case]] call autotest_fnc_waitFor;
        ["case gone and item back within 5 s", _gone] call autotest_fnc_check;
        ["relay removed", ((call acrex_relay_fnc_getRelays) findIf { isNull (_x get "object") || { (_x get "object") isEqualTo _case } }) == -1] call autotest_fnc_check;
    }, 30],

    ["A destroyed case stops relaying and frees the ground spike", {
        params ["_ctx"];
        private _gsa = _ctx get "gsa";
        private _radio = _ctx get "radio";
        private _case = [player, "acrex_relay_portable_deployed_olive", AGLToASL (ORIGIN vectorAdd [3, 3, 0]), 0] call acrex_relay_portable_fnc_deployServer;
        _ctx set ["case2", _case];
        private _racks = [{ count ([_this] call acre_sys_rack_fnc_getVehicleRacks) >= 3 }, 60, _case] call autotest_fnc_waitFor;
        ["racks within 60 s", _racks] call autotest_fnc_check;
        [[_case, "ACRE_VRC110"] call autotest_relayPortable_fnc_rack, _radio, player] call acre_sys_rack_fnc_mountRadio;
        [{ ([_this select 0] call acrex_relay_portable_fnc_getCaseRadio) isEqualTo [_this select 1] }, 10, [_case, _radio]] call autotest_fnc_waitFor;
        ["connect", [_case, _gsa] call acrex_relay_portable_fnc_connectServer] call autotest_fnc_check;
        private _relay = [_case] call autotest_relayPortable_fnc_relay;
        ["works", [{ [_this, "", ""] call acrex_relay_fnc_isRelayUsable }, 5, _relay] call autotest_fnc_waitFor] call autotest_fnc_check;

        _case setDamage 1;
        ["destroyed: relay does not work", [_relay, "", ""] call acrex_relay_fnc_isRelayUsable, false] call autotest_fnc_checkEqual;
        private _freed = [{ (_this select 1) getVariable ["acre_sys_gsa_connectedRadio", ""] isEqualTo "" && { ((_this select 0) getVariable ["acrex_relay_portable_cable", []]) isEqualTo [] } }, 5, [_case, _gsa]] call autotest_fnc_waitFor;
        ["ground spike freed and cable gone within 5 s", _freed] call autotest_fnc_check;
    }, 120],

    ["Cleanup", {
        params ["_ctx"];
        { deleteVehicle _x } forEach [_ctx getOrDefault ["case", objNull], _ctx getOrDefault ["case2", objNull], _ctx getOrDefault ["gsa", objNull]];
        while { "acrex_relay_portable_case_sand" in items player } do { player removeItem "acrex_relay_portable_case_sand" };
        private _gone = [{ ((call acrex_relay_fnc_getRelays) findIf { _x getOrDefault ["groundSpike", false] }) == -1 }, 5] call autotest_fnc_waitFor;
        ["no case relays left", _gone] call autotest_fnc_check;
    }],

    ["Connect: one entry per free ground spike in reach, nearest first", {
        params ["_ctx"];
        private _radio = (([] call acre_api_fnc_getCurrentRadioList) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" }) param [0, ""];
        ["player still has a PRC-152", _radio isNotEqualTo ""] call autotest_fnc_check;
        _ctx set ["radio", _radio];
        private _case = [player, "acrex_relay_portable_deployed_black", AGLToASL (ORIGIN vectorAdd [0, 20, 0]), 0] call acrex_relay_portable_fnc_deployServer;
        _ctx set ["case3", _case];
        ["racks within 60 s", [{ count ([_this] call acre_sys_rack_fnc_getVehicleRacks) >= 3 }, 60, _case] call autotest_fnc_waitFor] call autotest_fnc_check;
        [[_case, "ACRE_VRC110"] call autotest_relayPortable_fnc_rack, _radio, player] call acre_sys_rack_fnc_mountRadio;
        ["radio mounted", [{ ([_this select 0] call acrex_relay_portable_fnc_getCaseRadio) isEqualTo [_this select 1] }, 10, [_case, _radio]] call autotest_fnc_waitFor] call autotest_fnc_check;

        private _base = getPosASL _case;
        private _gs   = createVehicle ["vhf30108spike", ASLToATL (_base vectorAdd [3, 0, 0]), [], 0, "CAN_COLLIDE"];
        private _gsm  = createVehicle ["vhf30108Item",  ASLToATL (_base vectorAdd [0, 6, 0]), [], 0, "CAN_COLLIDE"];
        private _far  = createVehicle ["vhf30108Item",  ASLToATL (_base vectorAdd [15, 0, 0]), [], 0, "CAN_COLLIDE"];
        _ctx set ["spikes", [_gs, _gsm, _far]];
        private _children = [_case] call acrex_relay_portable_fnc_connectChildren;
        private _names = _children apply { (_x select 0) select 1 };
        ["two entries (15 m is out of reach)", count _children, 2, _names] call autotest_fnc_checkEqual;
        // names: "<type> (<distance> m)"; the distance is to the model centres
        private _spike = localize "STR_acrex_relay_portable_groundSpike" + " (";
        private _mast = localize "STR_acrex_relay_portable_groundSpikeMast" + " (";
        ["nearest first: spike, then spike with mast", [
            (_names param [0, ""]) select [0, count _spike],
            (_names param [1, ""]) select [0, count _mast]
        ], [_spike, _mast], _names] call autotest_fnc_checkEqual;
        ["connect to the ground spike without mast", [_case, _gs] call acrex_relay_portable_fnc_connectServer] call autotest_fnc_check;
        ["connected one gone from the list, the other stays", count ([_case, _radio, true] call acrex_relay_portable_fnc_findGroundSpike), 1] call autotest_fnc_checkEqual;
        ([[_case] call autotest_relayPortable_fnc_relay] call acrex_relay_fnc_getRelayAntenna) params ["", "", "_antenna"];
        ["antenna: ground spike without mast", _antenna, "ACRE_243CM_VHF_TNC"] call autotest_fnc_checkEqual;
    }, 90],

    ["Mast on and off: the case follows ACRE2's new ground spike object", {
        params ["_ctx"];
        private _case = _ctx get "case3";
        private _gs = (_ctx get "spikes") select 0;
        player addItemToBackpack "ACRE_VHF30108MAST";
        // unscheduled, like the ACE action: a test runs scheduled and could be paused in the middle of ACRE2's function
        isNil { [player, _gs, true] call acre_sys_gsa_fnc_handleMast };
        private _fnc_follows = {
            params ["_case", "_class"];
            private _gsa = [_case] call acrex_relay_portable_fnc_getCaseGroundSpike;
            !isNull _gsa && { typeOf _gsa == _class } && { ((_case getVariable ["acrex_relay_portable_cable", []]) param [3, objNull]) isEqualTo _gsa }
        };
        private _on = [{ _this call (_this select 2) }, 5, [_case, "vhf30108Item", _fnc_follows]] call autotest_fnc_waitFor;
        ["mast on: connected to the new object with mast, cable relaid within 5 s", _on] call autotest_fnc_check;
        ([[_case] call autotest_relayPortable_fnc_relay] call acrex_relay_fnc_getRelayAntenna) params ["", "", "_antenna"];
        ["antenna: with mast", _antenna, "ACRE_643CM_VHF_TNC"] call autotest_fnc_checkEqual;
        private _acreHelpers = missionNamespace getVariable ["acre_sys_core_connectorRopeHelpers", []];
        ["no ACRE2 player cable left on the case", _acreHelpers findIf { !isNull _x && { attachedTo _x isEqualTo _case } } == -1, _acreHelpers] call autotest_fnc_check;

        isNil { [player, [_case] call acrex_relay_portable_fnc_getCaseGroundSpike, false] call acre_sys_gsa_fnc_handleMast };
        private _off = [{ _this call (_this select 2) }, 5, [_case, "vhf30108spike", _fnc_follows]] call autotest_fnc_waitFor;
        ["mast off: connected to the new spike, cable relaid within 5 s", _off] call autotest_fnc_check;
        ([[_case] call autotest_relayPortable_fnc_relay] call acrex_relay_fnc_getRelayAntenna) params ["", "", "_antenna2"];
        ["antenna: without mast", _antenna2, "ACRE_243CM_VHF_TNC"] call autotest_fnc_checkEqual;
    }, 30],

    ["Ground spike picked up: connection and cable end", {
        params ["_ctx"];
        private _case = _ctx get "case3";
        private _gsa = [_case] call acrex_relay_portable_fnc_getCaseGroundSpike;
        ["connected before", !isNull _gsa] call autotest_fnc_check;
        isNil { [player, _gsa] call acre_sys_gsa_fnc_pickUp };
        private _ended = [{ isNull ([_this] call acrex_relay_portable_fnc_getCaseGroundSpike) && { (_this getVariable ["acrex_relay_portable_cable", []]) isEqualTo [] } }, 5, _case] call autotest_fnc_waitFor;
        ["connection and cable gone within 5 s", _ended] call autotest_fnc_check;
        ["ground spike gone", [{ isNull _this }, 3, _gsa] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["relay does not work", [[_case] call autotest_relayPortable_fnc_relay, "", ""] call acrex_relay_fnc_isRelayUsable, false] call autotest_fnc_checkEqual;

        [[_case, "ACRE_VRC110"] call autotest_relayPortable_fnc_rack, player] call acre_sys_rack_fnc_unmountRadio;
        { deleteVehicle _x } forEach ((_ctx get "spikes") + [_case]);
        { player removeItem _x } forEach ["ACRE_VHF30108", "ACRE_VHF30108SPIKE", "ACRE_VHF30108MAST"];
    }, 30],

    ["3DEN: radio at start, connected to the nearest ground spike at start", {
        params ["_ctx"];
        private _pos = AGLToASL (ORIGIN vectorAdd [0, 40, 0]);
        private _gsm = createVehicle ["vhf30108Item", ASLToATL (_pos vectorAdd [5, 0, 0]), [], 0, "CAN_COLLIDE"];
        // as the 3DEN attributes do: set in the same frame as the object is created, read by its init one frame later
        private _case = createVehicle ["acrex_relay_portable_deployed_sand", ASLToATL _pos, [], 0, "CAN_COLLIDE"];
        _case setVariable ["acrex_relay_portable_radio", "ACRE_PRC117F", true];
        _case setVariable ["acrex_relay_portable_connectAtStart", true, true];
        _ctx set ["case4", _case];
        _ctx set ["gsm4", _gsm];
        private _connected = [{ ([_this select 0] call acrex_relay_portable_fnc_getCaseGroundSpike) isEqualTo (_this select 1) }, 60, [_case, _gsm]] call autotest_fnc_waitFor;
        ["connected to the ground spike within 60 s", _connected] call autotest_fnc_check;
        private _radio = ([_case] call acrex_relay_portable_fnc_getCaseRadio) param [0, ""];
        ["radio at start is a PRC-117F", [_radio] call acre_api_fnc_getBaseRadio, "ACRE_PRC117F"] call autotest_fnc_checkEqual;
        ["in the VRC-103 rack", [[_case, "ACRE_VRC103"] call autotest_relayPortable_fnc_rack] call acre_sys_rack_fnc_getMountedRadio, _radio] call autotest_fnc_checkEqual;
        private _works = [{ [[_this] call autotest_relayPortable_fnc_relay, "", ""] call acrex_relay_fnc_isRelayUsable }, 5, _case] call autotest_fnc_waitFor;
        ["relay works", _works] call autotest_fnc_check;
        ["radio can be taken out", [[_case, "ACRE_VRC103"] call autotest_relayPortable_fnc_rack] call acre_sys_rack_fnc_isRadioRemovable] call autotest_fnc_check;
        { deleteVehicle _x } forEach [_case, _gsm];
        ["relay removed with the case", [{ ((call acrex_relay_fnc_getRelays) findIf { _x getOrDefault ["groundSpike", false] }) == -1 }, 5] call autotest_fnc_waitFor] call autotest_fnc_check;
    }, 90],

    ["Connection stays when the player who mounted the radio walks away", {
        params ["_ctx"];
        private _radio = _ctx get "radio";
        private _pos = AGLToASL (ORIGIN vectorAdd [0, 60, 0]);
        player setPosASL _pos;
        private _case = [player, "acrex_relay_portable_deployed_olive", _pos vectorAdd [2, 0, 0], 0] call acrex_relay_portable_fnc_deployServer;
        private _gsa = createVehicle ["vhf30108Item", ASLToATL (_pos vectorAdd [6, 0, 0]), [], 0, "CAN_COLLIDE"];
        _ctx set ["case5", _case];
        _ctx set ["gsa5", _gsa];
        ["racks within 60 s", [{ count ([_this] call acre_sys_rack_fnc_getVehicleRacks) >= 3 }, 60, _case] call autotest_fnc_waitFor] call autotest_fnc_check;
        [[_case, "ACRE_VRC110"] call autotest_relayPortable_fnc_rack, _radio, player] call acre_sys_rack_fnc_mountRadio;
        ["radio mounted", [{ ([_this select 0] call acrex_relay_portable_fnc_getCaseRadio) isEqualTo [_this select 1] }, 10, [_case, _radio]] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["connect", [_case, _gsa] call acrex_relay_portable_fnc_connectServer] call autotest_fnc_check;

        player setPosASL (_pos vectorAdd [0, 50, 0]);
        uiSleep 4;
        ["player 50 m away for 4 s: still connected", [_case] call acrex_relay_portable_fnc_getCaseGroundSpike, _gsa] call autotest_fnc_checkEqual;
        ["cable still there", ((_case getVariable ["acrex_relay_portable_cable", []]) param [3, objNull]), _gsa] call autotest_fnc_checkEqual;
        ["relay works", [[_case] call autotest_relayPortable_fnc_relay, "", ""] call acrex_relay_fnc_isRelayUsable] call autotest_fnc_check;

        player setPosASL _pos;
        [[_case, "ACRE_VRC110"] call autotest_relayPortable_fnc_rack, player] call acre_sys_rack_fnc_unmountRadio;
        ["radio back with the player", [{ _this in ([] call acre_api_fnc_getCurrentRadioList) }, 10, _radio] call autotest_fnc_waitFor] call autotest_fnc_check;
        { deleteVehicle _x } forEach [_case, _gsa];
        player setPosASL AGLToASL ORIGIN;
    }, 120],

    ["A rack of the case that got lost is added again, once", {
        params ["_ctx"];
        private _pos = AGLToASL (ORIGIN vectorAdd [0, 80, 0]);
        player setPosASL _pos;
        private _case = [player, "acrex_relay_portable_deployed_black", _pos vectorAdd [2, 0, 0], 0] call acrex_relay_portable_fnc_deployServer;
        private _fnc_racks = { [_this] call acre_sys_rack_fnc_getVehicleRacks };
        private _ready = [{ count ((_this select 0) call (_this select 1)) >= 3 }, 60, [_case, _fnc_racks]] call autotest_fnc_waitFor;
        ["three racks within 60 s", _ready] call autotest_fnc_check;

        // as if ACRE2 had never added it; the case itself has to notice (check 20 s after adding the racks)
        private _lost = [_case, "ACRE_VRC110"] call autotest_relayPortable_fnc_rack;
        private _left = (_case call _fnc_racks) - [_lost];
        _case setVariable ["acre_sys_rack_vehicleRacks", _left, true];
        ["the VRC-110 rack is gone", [count _left, [_case, "ACRE_VRC110"] call autotest_relayPortable_fnc_rack], [2, ""]] call autotest_fnc_checkEqual;

        private _back = [{ ([_this, "ACRE_VRC110"] call autotest_relayPortable_fnc_rack) isNotEqualTo "" }, 40, _case] call autotest_fnc_waitFor;
        private _rack = [_case, "ACRE_VRC110"] call autotest_relayPortable_fnc_rack;
        ["added again within 40 s", _back, [_lost, _rack]] call autotest_fnc_check;

        private _radio = _ctx getOrDefault ["radio", ""];
        [_rack, _radio, player] call acre_sys_rack_fnc_mountRadio;
        private _mounted = [{ ([_this select 0] call acrex_relay_portable_fnc_getCaseRadio) isEqualTo [_this select 1] }, 10, [_case, _radio]] call autotest_fnc_waitFor;
        ["the new rack takes a PRC-152", _mounted] call autotest_fnc_check;

        // the next check: nothing missing any more, no second rack
        uiSleep 22;
        private _classes = (_case call _fnc_racks) apply { toLower ([_x] call acre_sys_rack_fnc_getRackBaseClassname) };
        _classes sort true;
        ["still three racks after the next check", _classes, ["acre_vrc103", "acre_vrc110", "acre_vrc111"]] call autotest_fnc_checkEqual;
        ["the radio is still in its rack", [_case] call acrex_relay_portable_fnc_getCaseRadio, [_radio]] call autotest_fnc_checkEqual;

        [_rack, player] call acre_sys_rack_fnc_unmountRadio;
        ["radio back with the player", [{ _this in ([] call acre_api_fnc_getCurrentRadioList) }, 10, _radio] call autotest_fnc_waitFor] call autotest_fnc_check;
        deleteVehicle _case;
        player setPosASL AGLToASL ORIGIN;
    }, 160],

    ["A mounted radio is sent to the server at once", {
        params ["_ctx"];
        private _pos = AGLToASL (ORIGIN vectorAdd [0, 100, 0]);
        player setPosASL _pos;
        private _case = [player, "acrex_relay_portable_deployed_olive", _pos vectorAdd [2, 0, 0], 0] call acrex_relay_portable_fnc_deployServer;
        private _fnc_racks = { [_this] call acre_sys_rack_fnc_getVehicleRacks };
        private _ready = [{ count ((_this select 0) call (_this select 1)) >= 3 }, 60, [_case, _fnc_racks]] call autotest_fnc_waitFor;
        ["three racks within 60 s", _ready] call autotest_fnc_check;

        private _known = [{ ((_this select 0) call (_this select 1)) - acre_sys_data_forceHighPriorityIds isEqualTo [] }, 5, [_case, _fnc_racks]] call autotest_fnc_waitFor;
        ["ACRE2 sends the states of all three racks at once", _known, [_case call _fnc_racks, acre_sys_data_forceHighPriorityIds]] call autotest_fnc_check;

        // ACRE2 queues the state with the time to send it: 0 = next frame, without the fix 5 s from now
        private _rack = [_case, "ACRE_VRC110"] call autotest_relayPortable_fnc_rack;
        private _radio = _ctx getOrDefault ["radio", ""];
        private _times = [];
        isNil {
            [_rack, _radio, player] call acre_sys_rack_fnc_mountRadio;
            {
                _x params ["", "_id", "_event", "_data", "_time"];
                if (_id == _rack && { _event == "setState" } && { (_data select 0) == "mountedRadio" }) then { _times pushBack _time };
            } forEach acre_sys_data_eventQueue;
        };
        ["the mounted radio waits for nothing", _times, [0]] call autotest_fnc_checkEqual;

        [_rack, player] call acre_sys_rack_fnc_unmountRadio;
        ["radio back with the player", [{ _this in ([] call acre_api_fnc_getCurrentRadioList) }, 10, _radio] call autotest_fnc_waitFor] call autotest_fnc_check;
        deleteVehicle _case;
        player setPosASL AGLToASL ORIGIN;
    }, 100]
]
