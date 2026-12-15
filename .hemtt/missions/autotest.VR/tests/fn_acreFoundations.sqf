/*
* Author: Zorn
* Suite: ACRE2 foundations for relays and radio stations (issue #3, part of #2).
* Checks in the real game what the relay design relies on - nothing of this mod is tested here:
*   1. a rack with the "external" position on a static object (crate, mast): access on foot within 10 m,
*      radio keeps ID and settings with nobody near,
*   2. ground spike antenna (acre_sys_gsa) connected to a radio on the ground / in a rack within 10 m,
*   3. loudspeaker: rack radio set to external audio, the data ACRE's speaker logic uses (no TeamSpeak: no audio),
*   4. acre_api_fnc_setCustomSignalFunc, the -992 "still calculating" retry and the extension command process_signal.
* The suite logs the values it observes; a FAILED check is a finding, not a broken test.
* Moves the player around and gives him radios; everything is restored / deleted at the end.
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* [["acreFoundations"]] spawn autotest_fnc_runAll;
*
* Public: No
*/

[
    ["ACRE ready, player gets three AN/PRC-152", {
        params ["_ctx"];
        private _ready = [{ ACRE_DATA_SYNCED && {!isNil "ACRE_SERVER_INIT"} && {ACRE_MAP_LOADED} }, 60] call autotest_fnc_waitFor;
        ["ACRE data synced, server init, map loaded", _ready, [ACRE_DATA_SYNCED, !isNil "ACRE_SERVER_INIT", ACRE_MAP_LOADED]] call autotest_fnc_check;
        [format ["ACRE_CORE_INIT %1 (needs TeamSpeak), ts3id %2, signal model %3, terrainScaling %4, omni %5",
            missionNamespace getVariable ["ACRE_CORE_INIT", false],
            missionNamespace getVariable ["acre_sys_core_ts3id", "nil"],
            missionNamespace getVariable ["acre_sys_signal_signalModel", "nil"],
            missionNamespace getVariable ["acre_sys_signal_terrainScaling", "nil"],
            missionNamespace getVariable ["acre_sys_signal_omnidirectionalRadios", "nil"]]] call autotest_fnc_log;
        ["custom signal function before the suite: " + str (!isNil "acre_sys_signal_customSignalFunc")] call autotest_fnc_log;

        _ctx set ["playerPos", getPosASL player];
        _ctx set ["playerDir", getDir player];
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
        ["three PRC-152 with unique IDs within 30 s", _got, _radios] call autotest_fnc_check;
        _ctx set ["radios", _radios];

        // test area east of the player, away from the mission's units
        _ctx set ["origin", (getPosASL player) vectorAdd [200, 0, 0]];
    }, 90],

    ["1: rack on a crate and on a mast (initVehicleRacks + addRackToVehicle, external)", {
        params ["_ctx"];
        private _origin = _ctx get "origin";

        private _crate = createVehicle ["Box_NATO_Ammo_F", ASLToATL _origin, [], 0, "CAN_COLLIDE"];
        private _mast  = createVehicle ["Land_TTowerSmall_1_F", ASLToATL (_origin vectorAdd [0, 40, 0]), [], 0, "CAN_COLLIDE"];
        _ctx set ["objects", [_crate, _mast]];
        [format ["crate %1 isKindOf LandVehicle/Air/Ship_F: %2 | mast %3 isKindOf House: %4", typeOf _crate,
            ["LandVehicle", "Air", "Ship_F"] apply { _crate isKindOf _x }, typeOf _mast, _mast isKindOf "House"]] call autotest_fnc_log;

        private _setups = [
            [_crate, ["ACRE_VRC110", "Relay", "RLY", false, ["external"], [], "ACRE_PRC152", [], []]],
            [_mast,  ["ACRE_VRC103", "Relay", "RLY", false, ["external"], [], "ACRE_PRC117F", [], []]]
        ];
        private _results = [];
        {
            _x params ["_obj", "_config"];
            // condition {true}: with the default {} and no rack preset ACRE runs [_x] call {} as a condition
            ["initVehicleRacks returns true on " + typeOf _obj, [_obj, {true}] call acre_api_fnc_initVehicleRacks] call autotest_fnc_check;
            private _init = [{ [_this] call acre_api_fnc_areVehicleRacksInitialized }, 10, _obj] call autotest_fnc_waitFor;
            ["racks initialised on " + typeOf _obj, _init] call autotest_fnc_check;

            ["addRackToVehicle returns true on " + typeOf _obj, [_obj, _config, false, {true}] call acre_api_fnc_addRackToVehicle] call autotest_fnc_check;
            private _ok = [{
                private _racks = [_this] call acre_api_fnc_getVehicleRacks;
                _racks isNotEqualTo [] && { (toLower ([_racks select 0] call acre_api_fnc_getMountedRackRadio)) find "_id_" > -1 }
            }, 30, _obj] call autotest_fnc_waitFor;
            private _racks = [_obj] call acre_api_fnc_getVehicleRacks;
            private _rackId = _racks param [0, ""];
            private _radioId = if (_rackId isEqualTo "") then { "" } else { [_rackId] call acre_api_fnc_getMountedRackRadio };
            ["rack with a mounted radio ID on " + typeOf _obj + " within 30 s", _ok, [_racks, _radioId]] call autotest_fnc_check;
            ["ACE rack action class registered for " + typeOf _obj, (typeOf _obj) in (missionNamespace getVariable ["acre_sys_rack_initializedVehicleClasses", []])] call autotest_fnc_check;

            // ACRE first relates the rack radio to the rack object at [-1000,-1000]; the server's masterIdTracker moves it to the object
            private _first = [_radioId] call acre_sys_radio_fnc_getRadioObject;
            [format ["%1: radio object right after mounting: %2 at %3", _radioId, _first, if (isNil "_first") then { "nil" } else { getPosASL _first }]] call autotest_fnc_log;
            private _related = [{ private _o = [_this select 0] call acre_sys_radio_fnc_getRadioObject; !isNil "_o" && { _o isEqualTo (_this select 1) } }, 25, [_radioId, _obj]] call autotest_fnc_waitFor;
            ["getRadioObject of the rack radio becomes the object within 25 s", _related, [_radioId] call acre_sys_radio_fnc_getRadioObject] call autotest_fnc_check;
            _results pushBack [_obj, _rackId, _radioId];
        } forEach _setups;
        _ctx set ["racks", _results];
    }, 150],

    ["1: unit on foot within 10 m can use the rack radio", {
        params ["_ctx"];
        private _racks = _ctx getOrDefault ["racks", []];
        if (_racks isEqualTo []) exitWith { ["no racks"] call autotest_fnc_skip };

        {
            _x params ["_obj", "_rackId", "_radioId"];
            {
                private _dist = _x;
                player setPosASL ((getPosASL _obj) vectorAdd [_dist, 0, 0]);
                private _acc = [_rackId, player] call acre_sys_rack_fnc_isRackAccessible;
                [format ["%1 at %2 m ground distance: 3D distance %3 m (object height ASL %4, model centre %5) -> accessible %6",
                    typeOf _obj, _dist, (_obj distance player) toFixed 2, (getPosASL _obj) select 2, (getPosWorld _obj) select 2, _acc]] call autotest_fnc_log;
                // ACRE (hasAccessToVehicleSystem) compares "_vehicle distance _unit" <= 10: the 3D distance to the model centre,
                // so on a tall object (mast) the usable ground radius is smaller than 10 m
                [format ["%1 at %2 m: accessible exactly when the 3D distance is <= 10 m", typeOf _obj, _dist], _acc isEqualTo ((_obj distance player) <= 10), [_acc, _obj distance player]] call autotest_fnc_check;
            } forEach [5, 8, 9, 15];
            ["state allowed of " + _rackId, [_rackId, "getState", "allowed"] call acre_sys_data_fnc_dataEvent, ["external"]] call autotest_fnc_checkEqual;
        } forEach _racks;

        // use the crate's radio, as the ACE action "Use radio" does
        (_racks select 0) params ["_crate", "_rackId", "_radioId"];
        player setPosASL ((getPosASL _crate) vectorAdd [5, 0, 0]);
        ["isRadioAccessible at 5 m", [_radioId, player] call acre_sys_rack_fnc_isRadioAccessible] call autotest_fnc_check;
        ["getAccessibleVehicleRacks lists the rack", _rackId in ([_crate, player] call acre_sys_rack_fnc_getAccessibleVehicleRacks)] call autotest_fnc_check;
        [_crate, player, _radioId] call acre_sys_rack_fnc_startUsingMountedRadio;
        ["radio in ACRE_ACCESSIBLE_RACK_RADIOS", _radioId in ACRE_ACCESSIBLE_RACK_RADIOS, ACRE_ACCESSIBLE_RACK_RADIOS] call autotest_fnc_check;
        ["radio in acre_api_fnc_getCurrentRadioList", _radioId in ([] call acre_api_fnc_getCurrentRadioList)] call autotest_fnc_check;

        // settings
        [_radioId, 3] call acre_api_fnc_setRadioChannel;
        [_radioId, 0.4] call acre_api_fnc_setRadioVolume;
        ["channel set to 3", [_radioId] call acre_api_fnc_getRadioChannel, 3] call autotest_fnc_checkEqual;
        ["volume set to 0.4", [_radioId] call acre_api_fnc_getRadioVolume, 0.4] call autotest_fnc_checkEqual;

        // walking away: the rack PFH (1.1 s) takes the radio away
        player setPosASL ((getPosASL _crate) vectorAdd [15, 0, 0]);
        private _gone = [{ !(_this in ACRE_ACCESSIBLE_RACK_RADIOS) }, 6, _radioId] call autotest_fnc_waitFor;
        ["radio no longer usable at 15 m (rack PFH)", _gone, ACRE_ACCESSIBLE_RACK_RADIOS] call autotest_fnc_check;
    }, 60],

    ["1: rack radio keeps ID and settings with nobody near", {
        params ["_ctx"];
        private _racks = _ctx getOrDefault ["racks", []];
        if (_racks isEqualTo []) exitWith { ["no racks"] call autotest_fnc_skip };
        (_racks select 0) params ["_crate", "_rackId", "_radioId"];

        player setPosASL ((getPosASL _crate) vectorAdd [400, 0, 0]);
        ["player 400 m away, waiting 25 s (two full masterIdTracker searches)"] call autotest_fnc_log;
        uiSleep 25;

        ["still the same mounted radio", [_rackId] call acre_api_fnc_getMountedRackRadio, _radioId] call autotest_fnc_checkEqual;
        ["radio exists", [_radioId] call acre_sys_radio_fnc_radioExists] call autotest_fnc_check;
        ["channel still 3", [_radioId] call acre_api_fnc_getRadioChannel, 3] call autotest_fnc_checkEqual;
        ["volume still 0.4", [_radioId] call acre_api_fnc_getRadioVolume, 0.4] call autotest_fnc_checkEqual;
        private _o = [_radioId] call acre_sys_radio_fnc_getRadioObject;
        ["radio object still the crate", !isNil "_o" && { _o isEqualTo _crate }, if (isNil "_o") then { "nil" } else { _o }] call autotest_fnc_check;
        private _rackObjects = (nearestObjects [[-1000, -1000], ["ACRE_baseRack"], 1, true]) select { toLower typeOf _x == toLower _rackId };
        ["rack object still there", count _rackObjects, 1] call autotest_fnc_checkEqual;

        // back: usable again, settings kept
        player setPosASL ((getPosASL _crate) vectorAdd [5, 0, 0]);
        [_crate, player, _radioId] call acre_sys_rack_fnc_startUsingMountedRadio;
        ["usable again at 5 m", _radioId in ([] call acre_api_fnc_getCurrentRadioList)] call autotest_fnc_check;
        ["channel 3 seen on return", [_radioId] call acre_api_fnc_getRadioChannel, 3] call autotest_fnc_checkEqual;
        [_crate, player, _radioId] call acre_sys_rack_fnc_stopUsingMountedRadio;
        [_radioId, 1] call acre_api_fnc_setRadioChannel;
    }, 60],

    ["2: ground spike antenna with the radio on the ground and in a rack", {
        params ["_ctx"];
        private _radios = _ctx getOrDefault ["radios", []];
        private _racks = _ctx getOrDefault ["racks", []];
        if (count _radios < 3 || {_racks isEqualTo []}) exitWith { ["no radios or racks"] call autotest_fnc_skip };
        private _origin = _ctx get "origin";

        {
            [format ["%1 compatibleRadios: %2", _x, getArray (configFile >> "CfgAcreComponents" >> _x >> "compatibleRadios")]] call autotest_fnc_log;
        } forEach ["ACRE_243CM_VHF_TNC", "ACRE_643CM_VHF_TNC"];
        {
            [format ["%1 componentName: %2", _x, getText (configFile >> "CfgVehicles" >> _x >> "AcreComponents" >> "componentName")]] call autotest_fnc_log;
        } forEach ["vhf30108spike", "vhf30108Item"];

        // --- A: radio carried by the player
        private _radio = _radios select 1;
        private _spikePos = _origin vectorAdd [-40, 0, 0];
        player setPosASL (_spikePos vectorAdd [3, 0, 0]);
        private _spike = createVehicle ["vhf30108spike", ASLToATL _spikePos, [], 0, "CAN_COLLIDE"];
        (_ctx get "objects") pushBack _spike;
        ["PRC-152 compatible with the spike", [_spike, _radio] call acre_sys_gsa_fnc_isRadioCompatible] call autotest_fnc_check;

        ["acre_sys_gsa_connectGsa", [_spike, _radio, player]] call CBA_fnc_serverEvent;
        private _con = [{ ([_this select 1] call acre_sys_gsa_fnc_getConnectedGsa) isEqualTo (_this select 0) }, 5, [_spike, _radio]] call autotest_fnc_waitFor;
        ["A: connected while carried", _con, _spike getVariable ["acre_sys_gsa_connectedRadio", ""]] call autotest_fnc_check;
        private _ant = [_radio] call acre_sys_components_fnc_findAntenna;
        ["A: findAntenna uses the spike", (_ant findIf { (_x select 1) isEqualTo _spike }) > -1, _ant apply { [_x select 0, _x select 1] }] call autotest_fnc_check;

        // --- B: put the radio on the ground 4 m from the spike
        private _holder = objNull;
        isNil {
            _holder = createVehicle ["GroundWeaponHolder", ASLToATL (_spikePos vectorAdd [0, 4, 0]), [], 0, "CAN_COLLIDE"];
            _holder addItemCargoGlobal [_radio, 1];
            player removeItem _radio;
        };
        (_ctx get "objects") pushBack _holder;
        [format ["B: holder %1 isKindOf WeaponHolder %2, cargo %3", typeOf _holder, _holder isKindOf "WeaponHolder", itemCargo _holder]] call autotest_fnc_log;
        private _moved = [{ private _o = [_this select 0] call acre_sys_radio_fnc_getRadioObject; !isNil "_o" && { _o isEqualTo (_this select 1) } }, 15, [_radio, _holder]] call autotest_fnc_waitFor;
        private _o = [_radio] call acre_sys_radio_fnc_getRadioObject;
        ["B: getRadioObject becomes the ground holder within 15 s", _moved, if (isNil "_o") then { "nil" } else { _o }] call autotest_fnc_check;

        player setPosASL (_spikePos vectorAdd [60, 0, 0]);
        ["B: player 60 m away, waiting 15 s"] call autotest_fnc_log;
        uiSleep 15;
        private _stillB = ([_radio] call acre_sys_gsa_fnc_getConnectedGsa) isEqualTo _spike;
        _o = [_radio] call acre_sys_radio_fnc_getRadioObject;
        ["B: still connected with the radio on the ground 4 m away and no player near", _stillB,
            [_spike getVariable ["acre_sys_gsa_connectedRadio", ""], if (isNil "_o") then { "nil" } else { _o }, [_radio] call acre_sys_radio_fnc_radioExists]] call autotest_fnc_check;

        // control: holder moved 20 m from the spike -> the PFH must disconnect
        _holder setPosASL (_spikePos vectorAdd [0, 20, 0]);
        private _dis = [{ isNull ([_this] call acre_sys_gsa_fnc_getConnectedGsa) }, 6, _radio] call autotest_fnc_waitFor;
        ["B control: disconnected once the radio on the ground is 20 m away", _dis, _holder distance _spike] call autotest_fnc_check;

        // --- C: rack radio on the crate, mast antenna 5 m from the crate
        (_racks select 0) params ["_crate", "_rackId", "_rackRadio"];
        private _mastAnt = createVehicle ["vhf30108Item", ASLToATL ((getPosASL _crate) vectorAdd [0, 5, 0]), [], 0, "CAN_COLLIDE"];
        (_ctx get "objects") pushBack _mastAnt;
        player setPosASL ((getPosASL _crate) vectorAdd [3, 0, 0]);
        ["acre_sys_gsa_connectGsa", [_mastAnt, _rackRadio, player]] call CBA_fnc_serverEvent;
        _con = [{ ([_this select 1] call acre_sys_gsa_fnc_getConnectedGsa) isEqualTo (_this select 0) }, 5, [_mastAnt, _rackRadio]] call autotest_fnc_waitFor;
        ["C: rack radio connected to the mast antenna", _con] call autotest_fnc_check;
        player setPosASL ((getPosASL _crate) vectorAdd [400, 0, 0]);
        ["C: player 400 m away, waiting 15 s"] call autotest_fnc_log;
        uiSleep 15;
        ["C: still connected with the radio in a rack 5 m away", ([_rackRadio] call acre_sys_gsa_fnc_getConnectedGsa) isEqualTo _mastAnt] call autotest_fnc_check;
        // Not called here: acre_sys_components_fnc_findAntenna on a rack radio. It works (first run: rack whip on the crate +
        // ACRE_643CM_VHF_TNC at the mast antenna) but ACRE itself writes script errors to the RPT for every rack radio:
        // getConnectedGsa is asked for the rack ID (no "externalAntennaConnected" state -> nil) and the connector array of
        // the rack has nil holes (forEach _x undefined). Shown without calling it:
        private _rackState = [_rackId, "getState", "externalAntennaConnected"] call acre_sys_data_fnc_dataEvent;
        ["C: rack has no externalAntennaConnected state (cause of ACRE's getConnectedGsa error)", isNil "_rackState"] call autotest_fnc_check;
        private _conn = (acre_sys_data_radioData getVariable _rackId) getVariable ["acre_radioConnectionData", []];
        private _holes = 0;
        for "_i" from 0 to (count _conn - 1) do { if (isNil { _conn select _i }) then { _holes = _holes + 1 } };
        [format ["C: rack connectors: %1, empty (nil) entries: %2", count _conn, _holes]] call autotest_fnc_log;
        _ctx set ["mastAntenna", _mastAnt];
    }, 120],

    ["3: loudspeaker on the rack radio (data only, audio needs TeamSpeak)", {
        params ["_ctx"];
        private _racks = _ctx getOrDefault ["racks", []];
        private _radios = _ctx getOrDefault ["radios", []];
        if (_racks isEqualTo []) exitWith { ["no racks"] call autotest_fnc_skip };
        (_racks select 0) params ["_crate", "_rackId", "_radioId"];

        [format ["PRC-152 audio source before: %1", [_radioId] call acre_api_fnc_getRadioAudioSource]] call autotest_fnc_log;
        [format ["setRadioSpeaker returns %1", [_radioId, true] call acre_api_fnc_setRadioSpeaker]] call autotest_fnc_log;
        ["isRadioSpeaker after setRadioSpeaker", [_radioId] call acre_api_fnc_isRadioSpeaker] call autotest_fnc_check;
        ["isExternalAudio (what processRadioSpeaker asks)", [_radioId, "isExternalAudio"] call acre_sys_data_fnc_dataEvent] call autotest_fnc_check;

        private _pos = [_radioId, "getExternalAudioPosition"] call acre_sys_data_fnc_physicalEvent;
        ["getExternalAudioPosition is at the crate", (_pos distance getPosASL _crate) < 0.5, [_pos, getPosASL _crate]] call autotest_fnc_check;

        private _near = [(getPosASL _crate) vectorAdd [100, 0, 0], 150] call acre_sys_radio_fnc_nearRadios;
        ["nearRadios(150 m) from 100 m lists it", _radioId in _near, _near] call autotest_fnc_check;
        private _far = [(getPosASL _crate) vectorAdd [200, 0, 0], 150] call acre_sys_radio_fnc_nearRadios;
        ["nearRadios(150 m) from 200 m doesn't", !(_radioId in _far)] call autotest_fnc_check;

        // the 117F on the mast: no loudspeaker support in ACRE (isExternalAudio is hard-coded false)
        if (count _racks > 1) then {
            private _r117 = (_racks select 1) select 2;
            [format ["117F: setRadioSpeaker returns %1, setRadioAudioSource INTAUDIO returns %2", [_r117, true] call acre_api_fnc_setRadioSpeaker, [_r117, "INTAUDIO"] call acre_api_fnc_setRadioAudioSource]] call autotest_fnc_log;
            ["117F isExternalAudio false (no loudspeaker in ACRE)", [_r117, "isExternalAudio"] call acre_sys_data_fnc_dataEvent, false] call autotest_fnc_checkEqual;
            [format ["117F getExternalAudioPosition: %1", [_r117, "getExternalAudioPosition"] call acre_sys_data_fnc_physicalEvent]] call autotest_fnc_log;
        };
        {
            private _base = _x;
            [format ["%1 isExternalAudio function: %2", _base, getText (configFile >> "CfgAcreComponents" >> _base >> "Interfaces" >> "CfgAcreDataInterface" >> "isExternalAudio")]] call autotest_fnc_log;
        } forEach ["ACRE_PRC152", "ACRE_PRC148", "ACRE_PRC117F", "ACRE_PRC77", "ACRE_SEM70", "ACRE_SEM52SL"];

        // setRadioSpatial only accepts radios in the player's own list
        [format ["setRadioSpatial on the rack radio while not used: %1", [_radioId, "LEFT"] call acre_api_fnc_setRadioSpatial]] call autotest_fnc_log;

        // the real receive path: processRadioSpeaker with an AI unit "speaking" on the player's PRC-152 #1
        private _tx = _radios select 0;
        private _grp = createGroup [west, true];
        private _ai = _grp createUnit ["B_Soldier_F", ASLToATL ((getPosASL _crate) vectorAdd [300, 0, 0]), [], 0, "CAN_COLLIDE"];
        (_ctx get "objects") pushBack _ai;
        _ai setVariable ["acre_sys_core_currentSpeakingRadio", _tx];
        _ctx set ["ai", _ai];
        private _txData = [_tx, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent;
        private _rxData = [_radioId, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent;
        [format ["tx %1 %2 MHz %3 mW | rx %4 %5 MHz", _tx, _txData getVariable "frequencyTX", _txData getVariable "power", _radioId, _rxData getVariable "frequencyRX"]] call autotest_fnc_log;

        // fixed signal through the custom slot: getSignalCore -> findAntenna on a rack radio writes ACRE script errors (see test 2 C);
        // that the real calculation works for a rack radio was shown in the first run (-18.8 dBm)
        [{ [0.5, -60] }] call acre_api_fnc_setCustomSignalFunc;
        private _res = [];
        isNil {
            acre_sys_core_speaking_cache_valid = false;
            _res = [_ai, [_radioId]] call acre_sys_core_fnc_processRadioSpeaker;
        };
        [{}] call acre_api_fnc_setCustomSignalFunc;
        [format ["processRadioSpeaker: %1", _res]] call autotest_fnc_log;
        ["processRadioSpeaker returns the rack radio", (_res param [0, []]) param [1, ""], _radioId] call autotest_fnc_checkEqual;
        if (_res isNotEqualTo []) then {
            private _p = (_res select 0) select 3;
            ["params: isLoudspeaker true", _p select 3, true] call autotest_fnc_checkEqual;
            ["params: spatial [0,0,0] for a loudspeaker", _p select 4, [0, 0, 0]] call autotest_fnc_checkEqual;
        };
        // speaking.sqf then puts getExternalAudioPosition into the params and scales the volume by occlusion (findOcclusion, 0 beyond 150 m)
        private _occl = [_pos, (getPosASL _crate) vectorAdd [30, 0, 1.7], [_radioId] call acre_sys_radio_fnc_getRadioObject] call acre_sys_core_fnc_findOcclusion;
        [format ["findOcclusion from the crate to a listener 30 m away: %1", _occl]] call autotest_fnc_log;
        _ctx set ["loudspeaker", _radioId];
    }, 60],

    ["4: custom signal function and the -992 retry", {
        params ["_ctx"];
        private _radios = _ctx getOrDefault ["radios", []];
        private _ai = _ctx getOrDefault ["ai", objNull];
        private _rack = _ctx getOrDefault ["loudspeaker", ""];
        if (_radios isEqualTo [] || {isNull _ai} || {_rack isEqualTo ""}) exitWith { ["setup missing"] call autotest_fnc_skip };
        private _tx = _radios select 0;
        private _rxNear = _radios select 2;  // in the player's inventory, next to the tx radio
        private _txData = [_tx, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent;
        private _f = _txData getVariable "frequencyTX";
        private _mW = _txData getVariable "power";
        player setPosASL ((_ctx get "origin") vectorAdd [1500, 0, 0]);

        private _fnc_reset = {
            missionNamespace setVariable [_tx + "_running_count", 0];
            missionNamespace setVariable [_tx + "_best_signal", -992];
            missionNamespace setVariable [_tx + "_best_ant", ""];
        };

        acrex_test_sigCalls = [];
        [{
            private _r = _this call acre_sys_signal_fnc_getSignalCore;
            acrex_test_sigCalls pushBack [+_this, +_r];
            _r
        }] call acre_api_fnc_setCustomSignalFunc;
        ["custom function stored", !isNil "acre_sys_signal_customSignalFunc"] call autotest_fnc_check;

        // direct getSignal calls, like sc_speaking does, until the async extension result is back
        private _fnc_poll = {
            params ["_rx"];
            private _seq = [];
            private _t0 = diag_tickTime;
            private _r = [];
            while { diag_tickTime - _t0 < 5 } do {
                _r = [_f, _mW, _rx, _tx] call acre_sys_signal_fnc_getSignal;
                _seq pushBack (_r select 1);
                if ((_r select 1) != -992) exitWith {};
                uiSleep 0.02;
            };
            [_r, _seq, diag_tickTime - _t0]
        };
        // far receiver: PRC-152 #2, still on the ground from test 2 (no rack radio here: findAntenna on rack radios writes ACRE script errors)
        private _rxFar = _radios select 1;
        private _rxObj = [_rxFar] call acre_sys_radio_fnc_getRadioObject;
        [format ["far rx %1 on %2, %3 m from the player", _rxFar, _rxObj, round (player distance _rxObj)]] call autotest_fnc_log;
        call _fnc_reset;
        ([_rxFar] call _fnc_poll) params ["_r", "_seq", "_dt"];
        [format ["tx player -> far radio: %1 calls, %2 times -992, result %3 after %4 s", count _seq, { _x == -992 } count _seq, _r, _dt toFixed 3]] call autotest_fnc_log;
        ["result arrives (not -992) within 5 s", (_r select 1) != -992, _seq] call autotest_fnc_check;
        ["wrapper called on every getSignal call", count acrex_test_sigCalls, count _seq] call autotest_fnc_checkEqual;
        ["getSignal returns the wrapper's value", _r, (acrex_test_sigCalls select -1) select 1] call autotest_fnc_checkEqual;
        // handleSignalReturn computes the quality (0..1) from the value it held before the new dBm: it lags one result
        uiSleep 0.3;
        private _r2 = [_f, _mW, _rxFar, _tx] call acre_sys_signal_fnc_getSignal;
        uiSleep 0.3;
        private _r3 = [_f, _mW, _rxFar, _tx] call acre_sys_signal_fnc_getSignal;
        [format ["same pair again: after 0.3 s %1, after 0.6 s %2", _r2, _r3]] call autotest_fnc_log;
        private _farValue = _r3;

        // ACRE keeps the result per transmitter only (<tx>_best_signal): another receiver of the same tx
        call _fnc_reset;
        ([_rxNear] call _fnc_poll) params ["_rN", "_seqN"];
        uiSleep 0.3;
        _rN = [_f, _mW, _rxNear, _tx] call acre_sys_signal_fnc_getSignal;
        [format ["tx -> radio next to it (fresh): %1 after %2 calls", _rN, count _seqN]] call autotest_fnc_log;
        private _first = [_f, _mW, _rxFar, _tx] call acre_sys_signal_fnc_getSignal;
        uiSleep 1;
        private _later = [_f, _mW, _rxFar, _tx] call acre_sys_signal_fnc_getSignal;
        [format ["then tx -> far radio without reset: first %1, after 1 s %2 (its own value was %3)", _first, _later, _farValue]] call autotest_fnc_log;
        ["per-tx cache: far radio gets the near radio's value (not its own)", !(_later isEqualTo _farValue) && { _later isEqualTo _rN }, [_later, _farValue, _rN]] call autotest_fnc_check;

        // ACRE uses the returned value: fixed answer through processRadioSpeaker
        [{ [0.42, -77.5] }] call acre_api_fnc_setCustomSignalFunc;
        private _res = [];
        isNil {
            acre_sys_core_speaking_cache_valid = false;
            _res = [_ai, [_rack]] call acre_sys_core_fnc_processRadioSpeaker;
        };
        [format ["processRadioSpeaker with fixed custom value: %1", _res]] call autotest_fnc_log;
        ["signal data = custom return", (_res param [0, []]) param [2, []], [0.42, -77.5]] call autotest_fnc_checkEqual;
        ["signal quality in the audio params", ((_res param [0, []]) param [3, []]) param [1, -1], 0.42] call autotest_fnc_checkEqual;
        private _cached = _ai getVariable [format ["ACRE_%1CachedSampleTime", _rack], -1];
        ["normal value: next sample in 0.2 s", abs (_cached - (time + 0.2)) < 0.05, [_cached, time]] call autotest_fnc_check;

        // -992: ACRE forces a recheck on the next speaking tick
        [{ [0, -992] }] call acre_api_fnc_setCustomSignalFunc;
        isNil {
            acre_sys_core_speaking_cache_valid = false;
            _res = [_ai, [_rack]] call acre_sys_core_fnc_processRadioSpeaker;
        };
        _cached = _ai getVariable [format ["ACRE_%1CachedSampleTime", _rack], -1];
        [format ["processRadioSpeaker with -992: %1, cached sample time %2", _res, _cached]] call autotest_fnc_log;
        ["-992: cached sample time 0 (recheck next tick)", _cached, 0] call autotest_fnc_checkEqual;

        [{}] call acre_api_fnc_setCustomSignalFunc;
        ["custom function cleared", isNil "acre_sys_signal_customSignalFunc"] call autotest_fnc_check;
        call _fnc_reset;
    }, 60],

    ["4: process_signal with arbitrary positions", {
        params ["_ctx"];
        private _radios = _ctx getOrDefault ["radios", []];
        if (_radios isEqualTo []) exitWith { ["no radios"] call autotest_fnc_skip };
        private _tx = _radios select 0;
        private _txData = [_tx, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent;
        private _f = _txData getVariable "frequencyTX";
        private _mW = _txData getVariable "power";
        private _ant = [_tx] call acre_sys_components_fnc_findAntenna;
        private _antClass = if (_ant isEqualTo []) then { "ACRE_123CM_VHF_TNC" } else { (_ant select 0) select 0 };
        ["antenna class " + _antClass] call autotest_fnc_log;

        private _p0 = (_ctx get "origin") vectorAdd [0, -500, 2];
        private _legs = [
            ["100m", _p0 vectorAdd [100, 0, 0]],
            ["3km", _p0 vectorAdd [3000, 0, 0]],
            ["3km_500m_up", _p0 vectorAdd [3000, 0, 500]],
            ["6km", _p0 vectorAdd [0, 6000, 0]]
        ];
        acrex_test_ps = createHashMap;
        private _t0 = diag_tickTime;
        {
            _x params ["_name", "_rxPos"];
            [
                "process_signal",
                [
                    acre_sys_signal_signalModel,
                    "acrex_test_" + _name,
                    _p0, [0, 1, 0], _antClass,
                    _rxPos, [0, 1, 0], _antClass,
                    _f, _mW,
                    acre_sys_signal_terrainScaling,
                    diag_tickTime,
                    0,
                    acre_sys_signal_omnidirectionalRadios
                ],
                2,
                { params ["_args", "_result"]; acrex_test_ps set [_args select 0, [_result, diag_tickTime]] },
                [_name]
            ] call acre_sys_core_fnc_callExt;
        } forEach _legs;
        private _all = [{ count acrex_test_ps == 4 }, 10] call autotest_fnc_waitFor;
        ["all four legs answered within 10 s", _all, keys acrex_test_ps] call autotest_fnc_check;
        {
            private _e = acrex_test_ps getOrDefault [_x select 0, [[], -1]];
            [format ["leg %1: result %2 after %3 ms", _x select 0, _e select 0, round (((_e select 1) - _t0) * 1000)]] call autotest_fnc_log;
        } forEach _legs;
        private _sig = { ((acrex_test_ps getOrDefault [_this, [[]]]) select 0) param [1, -9999] };
        ["100 m stronger than 3 km", ("100m" call _sig) > ("3km" call _sig), ["100m" call _sig, "3km" call _sig]] call autotest_fnc_check;
        // VR is flat: line of sight either way, so the height only changes the distance (slightly weaker in the first run)
        ["rx height is used (3 km on the ground vs. 500 m up differ)", ("3km_500m_up" call _sig) != ("3km" call _sig), ["3km_500m_up" call _sig, "3km" call _sig]] call autotest_fnc_check;
        ["6 km weaker than 3 km", ("6km" call _sig) < ("3km" call _sig), ["6km" call _sig, "3km" call _sig]] call autotest_fnc_check;
    }, 30],

    ["Cleanup", {
        params ["_ctx"];
        [{}] call acre_api_fnc_setCustomSignalFunc;
        { player removeItem _x } forEach (_ctx getOrDefault ["radios", []]);
        { deleteVehicle _x } forEach (_ctx getOrDefault ["objects", []]);
        if (_ctx getOrDefault ["addedBackpack", false]) then { removeBackpack player };
        if ("playerPos" in _ctx) then {
            player setPosASL (_ctx get "playerPos");
            player setDir (_ctx get "playerDir");
        };
        acrex_test_sigCalls = nil;
        acrex_test_ps = nil;
        ["player back at the start", (getPosASL player) distance (_ctx getOrDefault ["playerPos", getPosASL player]) < 1] call autotest_fnc_check;
    }]
]
