/*
* Author: Zorn
* What a player does with a portable relay case (addon relay_portable), without its progress bars: one step on a client
* (scheduled, called by mptest_fnc_scenarioClient for mptest_fnc_scenarioCase).
*
* Arguments:
* 0: "state", "watch", "stop", "deploy", "giveRadio", "mount", "unmount", "takeAt", "holds", "event", "mast", "have", "trace", "where", "cable", "look", "look2", "cableWatch", "cableSeen", "ways", "clear", "drop" or "pickUp" <STRING>
* 1...: see there
*
* Return Value:
* Depends on the step <ARRAY>
*
* Example:
* ["giveRadio"] call mptest_fnc_caseAct
*
* Public: No
*/

#define CASE_ITEM "acrex_relay_portable_case_olive"
#define CASE_CLASS "acrex_relay_portable_deployed_olive"

params ["_step", ["_a", objNull], ["_b", objNull], ["_c", objNull]];

private _fnc_radios = { ([] call acre_api_fnc_getCurrentRadioList) select { ([_x] call acre_api_fnc_getBaseRadio) isEqualTo "ACRE_PRC152" } };
private _fnc_rack = {
    (([_this] call acre_sys_rack_fnc_getVehicleRacks) select { toLower ([_x] call acre_sys_rack_fnc_getRackBaseClassname) isEqualTo "acre_vrc110" }) param [0, ""]
};
private _fnc_until = {
    params ["_condition", "_timeout"];
    private _end = diag_tickTime + _timeout;
    waitUntil { (call _condition) || { diag_tickTime > _end } };
    call _condition
};

switch ( _step ) do {

    // case, ground spike, radio
    case "state": { [[_a, _b, _c] call mptest_fnc_caseState] };
    case "watch": { [["start", _a, _b] call mptest_fnc_caseWatch] };
    case "stop": { [["stop"] call mptest_fnc_caseWatch] };

    // position ASL -> [case]
    case "deploy": {
        private _old = allMissionObjects CASE_CLASS;
        ["acrex_relay_portable_deploy", [player, CASE_CLASS, _a, 0]] call CBA_fnc_serverEvent;
        private _new = [];
        [{ _new = (allMissionObjects CASE_CLASS) - _old; _new isNotEqualTo [] }, 10] call _fnc_until;
        [_new param [0, objNull]]
    };

    // one more PRC-152 -> [its ID]
    case "giveRadio": {
        private _old = call _fnc_radios;
        player addItem "ACRE_PRC152";
        private _new = [];
        [{ _new = (call _fnc_radios) - _old; _new isNotEqualTo [] }, 20] call _fnc_until;
        [_new param [0, ""]]
    };

    // radio class -> [ID of a new one]
    case "giveOther": {
        private _old = [] call acre_api_fnc_getCurrentRadioList;
        private _fnc_new = { (([] call acre_api_fnc_getCurrentRadioList) - _old) select { ([_x] call acre_api_fnc_getBaseRadio) isEqualTo _a } };
        player addItem _a;
        [{ (call _fnc_new) isNotEqualTo [] }, 20] call _fnc_until;
        [(call _fnc_new) param [0, ""]]
    };

    // case, radio, [rack type, server time]: mounts it at that time, whatever the other player does -> [mounted here, time]
    case "mountAt": {
        _c params ["_type", "_when"];
        private _rack = (([_a] call acre_sys_rack_fnc_getVehicleRacks) select { toLower ([_x] call acre_sys_rack_fnc_getRackBaseClassname) isEqualTo _type }) param [0, ""];
        waitUntil { serverTime >= _when };
        isNil { [_rack, _b, player] call acre_sys_rack_fnc_mountRadio };
        [([_rack] call acre_sys_rack_fnc_getMountedRadio) isEqualTo _b, serverTime]
    };

    // event for the server, its arguments, server time
    case "eventAt": {
        waitUntil { serverTime >= _c };
        [_a, _b] call CBA_fnc_serverEvent;
        [serverTime]
    };

    // case, radio: use it like with "Use radio" of the rack, as far as the rack can be reached
    // -> [uses it, [[ms since then, what ACRE2 says about it on this machine], ...]]
    case "use": {
        private _start = diag_tickTime;
        private _seen = [];
        private _fnc_note = {
            private _rack = [_b] call acre_sys_rack_fnc_getRackFromRadio;
            _seen pushBack [
                round (1000 * (diag_tickTime - _start)), _rack,
                // reachable, hearable, vehicle of the rack is this case, metres, allowed
                _rack isNotEqualTo "" && { [_rack, player] call acre_sys_rack_fnc_isRackAccessible }, _rack isNotEqualTo "" && { [_rack, player] call acre_sys_rack_fnc_isRackHearable },
                _rack isNotEqualTo "" && { ([_rack] call acre_sys_rack_fnc_getVehicleFromRack) isEqualTo _a }, _a distance player,
                if ( _rack isEqualTo "" ) then { [] } else { [_rack, "getState", "allowed"] call acre_sys_data_fnc_dataEvent },
                [_b] call acre_sys_radio_fnc_radioExists, +ACRE_ACCESSIBLE_RACK_RADIOS, +ACRE_HEARABLE_RACK_RADIOS, acre_sys_rack_rackPFH,
                // racks on this machine that hold this radio: more than one would be one of an earlier case
                ((nearestObjects [[-1000, -1000], ["ACRE_baseRack"], 1, true]) apply { typeOf _x }) select { ([_x] call acre_sys_rack_fnc_getMountedRadio) == _b },
                isNull objectParent player, player isEqualTo acre_player
            ];
        };
        // unscheduled like ACRE2 does it: for a closed case its fnc_hasAccessToVehicleSystem compares a role that is undefined,
        // which is an error only in scheduled code
        isNil {
            call _fnc_note;
            if ( [[_b] call acre_sys_rack_fnc_getRackFromRadio, player] call acre_sys_rack_fnc_isRackAccessible ) then { [_a, player, _b] call acre_sys_rack_fnc_startUsingMountedRadio };
            call _fnc_note;
        };
        private _uses = false;
        for "_i" from 1 to 6 do {
            uiSleep 0.5;
            isNil _fnc_note;
            // after 2.5 s: ACRE2 looks every 1.1 s whether the player may still use it
            if ( _i == 5 ) then { _uses = _b in ACRE_ACCESSIBLE_RACK_RADIOS };
        };
        [_uses, _seen]
    };
    case "uses": { [_a in (ACRE_ACCESSIBLE_RACK_RADIOS + ACRE_HEARABLE_RACK_RADIOS)] };

    // case, radio, [event, its arguments] half a second later (optional) -> [ms when mounted, ms of the event]
    case "mount": {
        private _rack = _a call _fnc_rack;
        private _times = [-1, -1];
        isNil {
            _times set [0, ["now"] call mptest_fnc_caseWatch];
            [_rack, _b, player] call acre_sys_rack_fnc_mountRadio;
        };
        if ( _c isEqualType [] ) then {
            uiSleep 0.5;
            _times set [1, ["now"] call mptest_fnc_caseWatch];
            _c call CBA_fnc_serverEvent;
        };
        _times
    };

    // case -> [ms]
    case "unmount": {
        private _rack = _a call _fnc_rack;
        private _time = -1;
        isNil {
            _time = ["now"] call mptest_fnc_caseWatch;
            [player, _a, _rack, [_rack] call acre_sys_rack_fnc_getMountedRadio] call acrex_relay_portable_fnc_takeRadio;
        };
        [_time]
    };

    // case, radio, server time: takes the radio out at that time, whatever the other player does -> [time]
    case "takeAt": {
        private _rack = [_b] call acre_sys_rack_fnc_getRackFromRadio;
        waitUntil { serverTime >= _c };
        isNil { [player, _a, _rack, _b] call acrex_relay_portable_fnc_takeRadio };
        [serverTime]
    };

    // radio class -> [radios of that kind this player carries]
    case "holds": {
        private _start = (toLower _a) + "_id_";
        [((items player) apply { toLower _x }) select { (_x find _start) == 0 }]
    };

    // event for the server, its arguments -> [ms]
    case "event": {
        private _time = ["now"] call mptest_fnc_caseWatch;
        [_a, _b] call CBA_fnc_serverEvent;
        [_time]
    };

    // title, case, [radio, seconds]: goes on in the background
    case "trace": { [_a, _b, _c select 0, _c select 1] call mptest_fnc_caseTrace; [true] };

    // object -> what this machine knows: [ASL, local here, vectorUp, vectorDir, getPosWorld]
    case "where": { [getPosASL _a, local _a, vectorUp _a, vectorDir _a, getPosWorld _a] };

    // case, ground spike -> where the cable starts and ends
    case "cable": { [_a, _b] call mptest_fnc_caseCable };

    // case, ground spike: the camera looks at both from the side for some seconds, for a picture
    case "look": {
        private _from = getPosASL _a;
        private _to = getPosASL _b;
        private _middle = (_from vectorAdd _to) vectorMultiply 0.5;
        private _side = (vectorNormalized (_to vectorDiff _from)) vectorCrossProduct [0, 0, 1];
        private _camera = "camera" camCreate ASLToAGL (_middle vectorAdd (_side vectorMultiply 7) vectorAdd [0, 0, 4]);
        _camera cameraEffect ["internal", "back"];
        _camera camSetTarget ASLToAGL (_middle vectorAdd [0, 0, 1.8]);
        _camera camCommit 0;
        // no grass in front of the case
        private _grid = getTerrainGrid;
        setTerrainGrid 50;
        [_camera, _grid] spawn {
            params ["_camera", "_grid"];
            uiSleep 8;
            setTerrainGrid _grid;
            _camera cameraEffect ["terminate", "back"];
            camDestroy _camera;
        };
        [true]
    };

    // case, ground spike: watches the cable in the background until "cableSeen", at most 5 min
    case "cableWatch": {
        mptest_cableWatch = [];
        mptest_cableWatching = true;
        [_a, _b] spawn {
            params ["_case", "_gsa"];
            private _end = diag_tickTime + 300;
            private _last = "";
            private _changed = -1e6;
            while { mptest_cableWatching && { diag_tickTime < _end } } do {
                ([_case, _gsa] call mptest_fnc_caseCable) params ["", "_ropes", "", "", "_ends", "_shape", "", "_id"];
                // another end at the case is another cable; the first one is the cable from before
                if ( _id isNotEqualTo _last ) then {
                    if ( _last isNotEqualTo "" || { _changed > 0 } ) then { _changed = diag_tickTime };
                    _last = _id;
                };
                if ( _changed < 0 && { _id isNotEqualTo "" } ) then { _changed = 0 };
                if ( diag_tickTime - _changed < 6 ) then {
                    mptest_cableWatch pushBack [round (1000 * (diag_tickTime - _changed)), _ropes, _ends apply { _x toFixed 2 }, (_shape select 4) toFixed 2];
                };
                uiSleep 0.2;
            };
        };
        [true]
    };
    // -> [[ms since the cable changed, ropes, [m from the end at the case, m from the connector], sag in m], ...]
    case "cableSeen": {
        mptest_cableWatching = false;
        [missionNamespace getVariable ["mptest_cableWatch", []]]
    };

    // [action, housings, mounted] -> see mptest_fnc_mountWays
    case "ways": { _a call mptest_fnc_mountWays };

    // case -> what this machine shows in the slot
    case "look2": {
        [
            _a getVariable ["acrex_relay_portable_shownRadio", "-"], (_a getVariable ["acrex_housings_radios", createHashMap]) getOrDefault [1, "-"],
            count (_a getVariable ["acrex_housings_radioModels", createHashMap]), local _a,
            ["empty", "prc77", "prc117f", "sem70", "prc152", "prc148"] apply { [_x, _a animationSourcePhase ("mount_1_" + _x), _a animationPhase ("mount_1_" + _x)] }
        ]
    };

    // ground spike, mast on <BOOL>
    case "mast": {
        isNil { [player, _a, _b] call acre_sys_gsa_fnc_handleMast };
        [true]
    };

    // radio -> [this player has it, its antenna, antenna of the other PRC-152, packed cases with the player, on the ground around]
    case "have": {
        private _radios = call _fnc_radios;
        // unscheduled like ACRE2 does it: scheduled, its findAntenna logs an error for a radio that was in a rack before
        private _fnc_antenna = {
            private _radio = _this;
            private _found = [];
            isNil { if ( _radio isNotEqualTo "" ) then { _found = [_radio] call acrex_relay_fnc_getAntennas } };
            (_found param [0, []]) param [0, ""]
        };
        private _ground = 0;
        {
            (getItemCargo _x) params ["_classes", "_counts"];
            private _index = _classes find CASE_ITEM;
            if ( _index != -1 ) then { _ground = _ground + (_counts select _index) };
        } forEach (nearestObjects [player, ["GroundWeaponHolder", "WeaponHolderSimulated"], 10]);
        [
            _a in _radios,
            ([_a, ""] select !(_a in _radios)) call _fnc_antenna,
            ((_radios - [_a]) param [0, ""]) call _fnc_antenna,
            { _x isEqualTo CASE_ITEM } count items player,
            _ground
        ]
    };

    // packed cases away again
    case "clear": {
        player removeItems CASE_ITEM;
        { deleteVehicle _x } forEach (nearestObjects [player, ["GroundWeaponHolder"], 10]);
        [true]
    };

    // radio -> [what it lies in]
    case "drop": {
        private _holder = createVehicle ["GroundWeaponHolder", getPosATL player, [], 0, "CAN_COLLIDE"];
        player removeItem _a;
        _holder addItemCargoGlobal [_a, 1];
        uiSleep 2;
        [_holder]
    };

    // radio, what it lies in -> [this player has it]
    case "pickUp": {
        deleteVehicle _b;
        player addItem _a;
        [[{ _a in (call _fnc_radios) }, 10] call _fnc_until]
    };

    default { [] };
}
