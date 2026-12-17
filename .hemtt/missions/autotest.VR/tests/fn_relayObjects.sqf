/*
* Author: Zorn
* Suite: relay objects for 3DEN and Zeus (issue #5, part of #2).
* Creates the medium and large relay object like Zeus does (createVehicle on the server) and checks that they
* become relays with the values of their config, get their rack radios and can be switched off and destroyed.
* A transmission over the medium relay object is measured like in relaySignal (radios on the ground, low power).
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* [["relayObjects"]] spawn autotest_fnc_runAll;
*
* Public: No
*/

#define LOW_POWER 0.001

[
    ["Config: two relay objects for 3DEN and Zeus", {
        params ["_ctx"];
        private _classes = ["acrex_relay_medium", "acrex_relay_large"];
        _ctx set ["classes", _classes];
        ["listed in CfgPatches units[] (Zeus)", (_classes - getArray (configFile >> "CfgPatches" >> "acrex_relay" >> "units")), []] call autotest_fnc_checkEqual;
        {
            private _cfg = configFile >> "CfgVehicles" >> _x;
            [_x + " exists", isClass _cfg] call autotest_fnc_check;
            [_x + " scope / scopeCurator", [getNumber (_cfg >> "scope"), getNumber (_cfg >> "scopeCurator")], [2, 2]] call autotest_fnc_checkEqual;
            [_x + " 3DEN category", [getText (_cfg >> "editorCategory"), getText (_cfg >> "editorSubcategory")], ["acrex_relay_category", "acrex_relay_relays"]] call autotest_fnc_checkEqual;
            [_x + " attributes active + preset", ["acrex_relay_active", "acrex_relay_preset"] select { !isClass (_cfg >> "Attributes" >> _x) }, []] call autotest_fnc_checkEqual;
            [_x + " ACE action check", ["acrex_relay_check"] select { !isClass (_cfg >> "ACE_Actions" >> "ACE_MainActions" >> _x) }, []] call autotest_fnc_checkEqual;
            [_x + " antenna class known to ACRE2", isClass (configFile >> "CfgAcreComponents" >> getText (_cfg >> "acrex_relay_antenna"))] call autotest_fnc_check;
        } forEach _classes;
        ["large has three racks, medium one", _classes apply { count getArray (configFile >> "CfgVehicles" >> _x >> "acrex_relay_racks") }, [1, 3]] call autotest_fnc_checkEqual;
    }],

    ["Placed objects become relays with their rack radios", {
        params ["_ctx"];
        call autotest_relay_fnc_reset;
        _ctx set ["objects", []];
        private _origin = AGLToASL [4250, 2600, 0];
        private _medium = createVehicle ["acrex_relay_medium", ASLToATL _origin, [], 0, "CAN_COLLIDE"];
        private _large  = createVehicle ["acrex_relay_large",  ASLToATL (_origin vectorAdd [300, 0, 0]), [], 0, "CAN_COLLIDE"];
        (_ctx get "objects") append [_medium, _large];
        _ctx set ["medium", _medium];
        _ctx set ["large", _large];
        {
            private _bb = boundingBoxReal _x;
            [format ["%1: model height %2 m (boundingBoxReal z %3..%4), boundingCenter %5", typeOf _x,
                ((_bb select 1) select 2) - ((_bb select 0) select 2), (_bb select 0) select 2, (_bb select 1) select 2, boundingCenter _x]] call autotest_fnc_log;
        } forEach [_medium, _large];

        private _listed = [{ private _o = (call acrex_relay_fnc_getRelays) apply { _x get "object" }; (_this select 0) in _o && { (_this select 1) in _o } }, 5, [_medium, _large]] call autotest_fnc_waitFor;
        ["both objects in the relay list within 5 s", _listed] call autotest_fnc_check;
        if (!_listed) exitWith { autotest_endSuite = "a placed tower doesn't become a relay" };

        {
            _x params ["_object", "_racks"];
            private _relay = (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _object } param [0, createHashMap];
            private _cfg = configOf _object;
            [typeOf _object + ": values from the config", [_relay get "antenna", _relay get "height", _relay get "powerFactor"],
                [getText (_cfg >> "acrex_relay_antenna"), getNumber (_cfg >> "acrex_relay_antennaHeight"), getNumber (_cfg >> "acrex_relay_powerFactor")]] call autotest_fnc_checkEqual;
            [typeOf _object + ": active", [_object] call acrex_relay_fnc_isRelayActive] call autotest_fnc_check;

            private _gotRadio = [{
                private _r = (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _this } param [0, createHashMap];
                (count ([_r] call acrex_relay_fnc_getRelayRadios)) == count (getArray (configOf (_r getOrDefault ["object", objNull]) >> "acrex_relay_racks")) && { count _r > 0 }
            }, 60, _object] call autotest_fnc_waitFor;
            _relay = (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _object } param [0, createHashMap];
            private _relayRadios = [_relay] call acrex_relay_fnc_getRelayRadios;
            [typeOf _object + ": relay radios from all racks within 60 s (client side)", _gotRadio, _relayRadios] call autotest_fnc_check;
            if (!_gotRadio) then { autotest_endSuite = typeOf _object + " didn't get its radios within 60 s" };
            [typeOf _object + ": no radio stored by the server", _relay get "radio", ""] call autotest_fnc_checkEqual;
            [typeOf _object + ": rack count", count ([_object getVariable ["acrex_relay_rackObject", _object]] call acre_api_fnc_getVehicleRacks), _racks] call autotest_fnc_checkEqual;
            if (_gotRadio) then {
                private _radioMW = ([_relayRadios select 0, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "power";
                [typeOf _object + ": relay power = radio power * factor", [_relay] call acrex_relay_fnc_getRelayPower, _radioMW * (_relay get "powerFactor")] call autotest_fnc_checkEqual;
            };
        } forEach [[_medium, 1], [_large, 3]];
    }, 150],

    ["Radio off = relay off, check relay, destroyed object", {
        params ["_ctx"];
        private _medium = _ctx getOrDefault ["medium", objNull];
        if (isNull _medium) exitWith { ["setup missing"] call autotest_fnc_skip };

        [_medium, false] call acrex_relay_fnc_setRelayActive;
        ["switched off by script", [_medium] call acrex_relay_fnc_isRelayActive, false] call autotest_fnc_checkEqual;
        ["finding: switched off by the mission", [_medium, 3] call acrex_relay_fnc_getRelayFindings, [false, localize "STR_acrex_relay_finding_inactive"]] call autotest_fnc_checkEqual;
        [_medium, true] call acrex_relay_fnc_setRelayActive;

        // the radio is the switch for players: radio off = relay off
        private _radio = ([(call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _medium } select 0] call acrex_relay_fnc_getRelayRadios) select 0;
        [_radio, "setOnOffState", 0] call acre_sys_data_fnc_dataEvent;
        private _off = [{ !(([_this] call acrex_relay_fnc_getRelayStatus) get "works") }, 5, _medium] call autotest_fnc_waitFor;
        ["radio off: relay does not work", _off] call autotest_fnc_check;
        ["radio off: findings", [0, 1, 2, 3] apply { ([_medium, _x] call acrex_relay_fnc_getRelayFindings) select 0 }, [true, false, true, false]] call autotest_fnc_checkEqual;
        [_radio, "setOnOffState", 1] call acre_sys_data_fnc_dataEvent;
        private _on = [{ ([_this] call acrex_relay_fnc_getRelayStatus) get "works" }, 5, _medium] call autotest_fnc_waitFor;
        ["radio on: relay works", _on] call autotest_fnc_check;

        // the ACE action: a progress bar per step, then the findings. With relay chains the last step is the other relays it reaches
        private _maxRelays = acrex_relay_set_maxRelays;
        ["acrex_relay_set_maxRelays", 3, 0, "server"] call CBA_settings_fnc_set;
        [{ acrex_relay_set_maxRelays == 3 }, 5] call autotest_fnc_waitFor;
        autotest_relayChecked = [];
        private _handler = ["acrex_relay_checked", { autotest_relayChecked = _this }] call CBA_fnc_addEventHandler;
        private _cfg = configOf _medium >> "ACE_Actions" >> "ACE_MainActions" >> "acrex_relay_check";
        private _target = _medium;
        ["ACE condition", call compile getText (_cfg >> "condition")] call autotest_fnc_check;
        call compile getText (_cfg >> "statement");
        ["check done within 15 s", [{ autotest_relayChecked isNotEqualTo [] }, 15] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["five findings, all fine", (autotest_relayChecked param [1, []]) apply { _x select 0 }, [true, true, true, true, true]] call autotest_fnc_checkEqual;
        [format ["findings %1", autotest_relayChecked param [1, []]]] call autotest_fnc_log;
        private _large = _ctx get "large";
        ["connected to the large relay", (([_medium] call acrex_relay_fnc_getConnections) select 0) apply { _x select 0 }, [_large]] call autotest_fnc_checkEqual;

        // one relay per transmission: without that step
        ["acrex_relay_set_maxRelays", 1, 0, "server"] call CBA_settings_fnc_set;
        [{ acrex_relay_set_maxRelays == 1 }, 5] call autotest_fnc_waitFor;
        autotest_relayChecked = [];
        call compile getText (_cfg >> "statement");
        [{ autotest_relayChecked isNotEqualTo [] }, 15] call autotest_fnc_waitFor;
        ["one relay per transmission: four findings, all fine", (autotest_relayChecked param [1, []]) apply { _x select 0 }, [true, true, true, true]] call autotest_fnc_checkEqual;
        ["acrex_relay_set_maxRelays", _maxRelays, 0, "server"] call CBA_settings_fnc_set;
        ["acrex_relay_checked", _handler] call CBA_fnc_removeEventHandler;
        hint "";

        _large setDamage [1, false];
        ["destroyed large relay is not active", [_large] call acrex_relay_fnc_isRelayActive, false] call autotest_fnc_checkEqual;
    }, 60],

    ["A transmission over the medium relay object", {
        params ["_ctx"];
        private _medium = _ctx getOrDefault ["medium", objNull];
        if (isNull _medium) exitWith { ["setup missing"] call autotest_fnc_skip };
        if (backpack player isEqualTo "") then {
            player addBackpack "B_AssaultPack_rgr";
            _ctx set ["addedBackpack", true];
        };
        _ctx set ["playerPos", getPosASL player];

        private _before = [] call acre_api_fnc_getCurrentRadioList;
        for "_i" from 1 to 2 do { player addItemToBackpack "ACRE_PRC152" };
        [{ count ((([] call acre_api_fnc_getCurrentRadioList) - _this) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" }) >= 2 }, 30, _before] call autotest_fnc_waitFor;
        private _radios = (([] call acre_api_fnc_getCurrentRadioList) - _before) select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" };
        ["two PRC-152", count _radios, 2] call autotest_fnc_checkEqual;
        if (count _radios < 2) exitWith { autotest_endSuite = format ["only %1 of 2 radios", count _radios] };
        _ctx set ["radios", _radios];
        _radios params ["_tx", "_rx"];

        {
            _x params ["_radio", "_pos"];
            private _holder = objNull;
            isNil {
                _holder = createVehicle ["GroundWeaponHolder", ASLToATL _pos, [], 0, "CAN_COLLIDE"];
                _holder addItemCargoGlobal [_radio, 1];
                player removeItem _radio;
            };
            (_ctx get "objects") pushBack _holder;
            [{ private _o = [_this select 0] call acre_sys_radio_fnc_getRadioObject; !isNil "_o" && { _o isEqualTo (_this select 1) } }, 20, [_radio, _holder]] call autotest_fnc_waitFor;
        } forEach [[_tx, AGLToASL [500, 2600, 0]], [_rx, AGLToASL [8000, 2600, 0]]];

        private _f = ([_tx, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "frequencyTX";
        private _fnc_measure = {
            params ["_on"];
            acrex_relay_trackRelayUse = true;
            [_medium, _on] call acrex_relay_fnc_setRelayActive;
            missionNamespace setVariable [_tx + "_running_count", 0];
            missionNamespace setVariable [_tx + "_best_signal", -992];
            missionNamespace setVariable [_tx + "_best_ant", ""];
            private _result = [0, -992];
            for "_i" from 1 to 10 do {
                _result = [_f, LOW_POWER, _rx, _tx] call acrex_relay_fnc_getSignal;
                uiSleep 0.25;
            };
            [_result, acrex_relay_lastRelayUse getOrDefault [_tx + ">" + _rx, "?"]]
        };
        private _off = [false] call _fnc_measure;
        private _on = [true] call _fnc_measure;
        [format ["direct %1 | over the medium relay %2", _off, _on]] call autotest_fnc_log;
        ["relay object improves the signal", ((_on select 0) select 0) > ((_off select 0) select 0), [_on, _off]] call autotest_fnc_check;
        ["relay object recorded as used", (_on select 1) isNotEqualTo "", _on select 1] call autotest_fnc_check;

        // Tuned: only the frequency the relay's radio is set to
        private _relay = { (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _medium } select 0 };
        private _relayRadio = ([call _relay] call acrex_relay_fnc_getRelayRadios) select 0;
        private _relayF = { ([_relayRadio, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "frequencyTX" };
        ["relay and speaker start on the same frequency", call _relayF, _f] call autotest_fnc_checkEqual;
        [_medium, [["mode", "tuned"]]] call acrex_relay_fnc_updateRelay;
        private _same = [true] call _fnc_measure;
        ["tuned, same frequency: relay used", (_same select 1) isNotEqualTo "", _same] call autotest_fnc_check;

        [_relayRadio, 2] call acre_api_fnc_setRadioChannel;
        uiSleep 1;
        ["the relay's radio is on another frequency", abs ((call _relayF) - _f) > 0.01, call _relayF] call autotest_fnc_check;
        private _other = [true] call _fnc_measure;
        ["tuned, other frequency: no relay used", _other select 1, ""] call autotest_fnc_checkEqual;
        ["tuned, other frequency: as good as direct", (_other select 0) select 0, (_off select 0) select 0] call autotest_fnc_checkEqual;

        [_medium, [["mode", "simple"]]] call acrex_relay_fnc_updateRelay;
        private _simple = [true] call _fnc_measure;
        ["simple: the relay forwards it on any channel", (_simple select 1) isNotEqualTo "", _simple] call autotest_fnc_check;
        [_relayRadio, 1] call acre_api_fnc_setRadioChannel;

        // out of the radio's range: nothing is calculated for the relay, neither the estimate nor a leg
        private _relayId = (call _relay) get "id";
        private _before = keys acrex_relay_legs;
        private _f343 = 2400;
        isNil { [_f343, LOW_POWER, _rx, _tx] call acrex_relay_fnc_getSignal };
        ["2400 MHz is not forwarded and no leg is asked", (keys acrex_relay_legs) - _before, []] call autotest_fnc_checkEqual;
        ["2400 MHz: no radio of the relay", isNil { [call _relay, _f343, _rx, _tx] call acrex_relay_fnc_getForwardRadio }] call autotest_fnc_check;
        [format ["relay %1 forwards %2", _relayId, ([_medium] call acrex_relay_fnc_getRelayStatus) get "forwards"]] call autotest_fnc_log;
    }, 120],

    ["Cleanup", {
        params ["_ctx"];
        { deleteVehicle _x } forEach (_ctx getOrDefault ["objects", []]);
        { player removeItem _x } forEach (_ctx getOrDefault ["radios", []]);
        if (_ctx getOrDefault ["addedBackpack", false]) then { removeBackpack player };
        if ("playerPos" in _ctx) then { player setPosASL (_ctx get "playerPos") };
        private _gone = [{ (call acrex_relay_fnc_getRelays) isEqualTo [] }, 5] call autotest_fnc_waitFor;
        ["no relays left", _gone, call acrex_relay_fnc_getRelays] call autotest_fnc_check;
    }],

    ["Rack radios usable on foot from the ground at the tower foot", {
        params ["_ctx"];
        private _playerPos = getPosASL player;
        private _objects = [];
        private _origin = AGLToASL [4250, 3400, 0];
        {
            _objects pushBack (createVehicle [_x, ASLToATL (_origin vectorAdd [_forEachIndex * 300, 0, 0]), [], 0, "CAN_COLLIDE"]);
        } forEach ["acrex_relay_medium", "acrex_relay_large"];

        {
            private _tower = _x;
            private _type = typeOf _tower;
            private _ready = [{
                private _r = (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _this } param [0, createHashMap];
                (count ([_r] call acrex_relay_fnc_getRelayRadios)) == count (getArray (configOf (_r getOrDefault ["object", objNull]) >> "acrex_relay_racks")) && { count _r > 0 }
            }, 60, _tower] call autotest_fnc_waitFor;
            [_type + ": relay radio ready", _ready] call autotest_fnc_check;
            if (!_ready) then { continue };

            private _radio = ([(call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _tower } select 0] call acrex_relay_fnc_getRelayRadios) select 0;
            private _rackVehicle = [[_radio] call acre_sys_rack_fnc_getRackFromRadio] call acre_sys_rack_fnc_getVehicleFromRack;
            private _rackIds = [_rackVehicle] call acre_api_fnc_getVehicleRacks;
            private _height = ((getPosWorld _rackVehicle) select 2) - ((getPosASL _rackVehicle) select 2);
            [format ["%1: racks on %2, %3 m from the tower position, model centre %4 m above the ground", _type, typeOf _rackVehicle,
                ((getPosASL _rackVehicle) distance2D (getPosASL _tower)) toFixed 1, _height toFixed 2]] call autotest_fnc_log;
            [_type + ": racks on the rack object, attached to the tower", [_rackVehicle isNotEqualTo _tower, attachedTo _rackVehicle], [true, _tower]] call autotest_fnc_checkEqual;
            [_type + ": rack object is low (model centre < 3 m)", _height < 3, _height] call autotest_fnc_check;
            _ctx set [_type + "_rackObject", _rackVehicle];

            // free on all sides: no part of the tower within 1.5 m, at knee and chest height
            private _blocked = [];
            {
                private _from = (getPosASL _rackVehicle) vectorAdd [0, 0, _x];
                for "_angle" from 0 to 345 step 15 do {
                    private _hits = lineIntersectsSurfaces [_from, _from vectorAdd [1.5 * sin _angle, 1.5 * cos _angle, 0], _rackVehicle, player, true, 1, "VIEW", "GEOM"];
                    if (_hits isNotEqualTo []) then { _blocked pushBack [_x, _angle] };
                };
            } forEach [0.4, 1.3];
            [_type + ": rack object free on all sides (1.5 m)", _blocked, []] call autotest_fnc_checkEqual;

            {
                private _dist = _x;
                player setPosASL ((getPosASL _rackVehicle) vectorAdd [_dist, 0, 0]);
                private _accessible = _rackIds select { [_x, player] call acre_sys_rack_fnc_isRackAccessible };
                [format ["%1: all %2 racks accessible from the ground at %3 m (3D distance %4 m)", _type, count _rackIds, _dist, (_rackVehicle distance player) toFixed 1],
                    count _accessible == count _rackIds, _accessible] call autotest_fnc_check;
            } forEach [2, 5, 8];

            // as the ACE action "Use radio" does
            player setPosASL ((getPosASL _rackVehicle) vectorAdd [5, 0, 0]);
            [_rackVehicle, player, _radio] call acre_sys_rack_fnc_startUsingMountedRadio;
            [_type + ": relay radio usable at 5 m", _radio in ACRE_ACCESSIBLE_RACK_RADIOS, ACRE_ACCESSIBLE_RACK_RADIOS] call autotest_fnc_check;
            player setPosASL ((getPosASL _rackVehicle) vectorAdd [40, 0, 0]);
            private _gone = [{ !(_this in ACRE_ACCESSIBLE_RACK_RADIOS) }, 6, _radio] call autotest_fnc_waitFor;
            [_type + ": radio no longer usable at 40 m", _gone] call autotest_fnc_check;
        } forEach _objects;

        { deleteVehicle _x } forEach _objects;
        player setPosASL _playerPos;
        private _rackObjects = ["acrex_relay_medium_rackObject", "acrex_relay_large_rackObject"] apply { _ctx getOrDefault [_x, objNull] };
        private _deleted = [{ _this findIf { !isNull _x } == -1 }, 5, _rackObjects] call autotest_fnc_waitFor;
        ["rack objects deleted with their towers", _deleted, _rackObjects] call autotest_fnc_check;
        private _gone = [{ (call acrex_relay_fnc_getRelays) isEqualTo [] }, 5] call autotest_fnc_waitFor;
        ["no relays left", _gone, call acrex_relay_fnc_getRelays] call autotest_fnc_check;
    }, 180],

    ["Own rack radios, unknown radio, adding again, destroyed tower, ACE action", {
        params ["_ctx"];
        private _tower = createVehicle ["acrex_relay_large", [4250, 4200, 0], [], 0, "CAN_COLLIDE"];
        _ctx set ["tower7", _tower];
        private _fnc_relay = { params ["_t"]; (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _t } param [0, createHashMap] };
        private _ready = [{
            _this params ["_t", "_fnc"];
            private _r = [_t] call _fnc;
            count _r > 0 && { count ([_r] call acrex_relay_fnc_getRelayRadios) == 3 }
        }, 60, [_tower, _fnc_relay]] call autotest_fnc_waitFor;
        ["three rack radios found", _ready] call autotest_fnc_check;
        if (!_ready) exitWith { deleteVehicle _tower };
        private _relay = [_tower] call _fnc_relay;
        private _radios = [_relay] call acrex_relay_fnc_getRelayRadios;
        private _id = _relay get "id";

        // ACE: the class actions were compiled with the vanilla event handlers kept (review 9)
        private _actions = str (ace_interact_menu_ActNamespace getOrDefault ["acrex_relay_large", []]);
        ["ACE class action of the relay compiled", _actions find "acrex_relay_check" > -1] call autotest_fnc_check;

        // review 4/6: every rack radio is the relay's own; an unknown radio makes the relay unusable, without a script error
        ["transmitting from rack radio 1: relay not usable", [_relay, "acre_prc152_id_999", _radios select 0] call acrex_relay_fnc_isRelayUsable, false] call autotest_fnc_checkEqual;
        ["transmitting from rack radio 2: relay not usable", [_relay, "acre_prc152_id_999", _radios select 1] call acrex_relay_fnc_isRelayUsable, false] call autotest_fnc_checkEqual;
        ["receiving on rack radio 2: relay not usable", [_relay, _radios select 1, "acre_prc152_id_998"] call acrex_relay_fnc_isRelayUsable, false] call autotest_fnc_checkEqual;
        ["other radios: relay usable", [_relay, "acre_prc152_id_999", "acre_prc152_id_998"] call acrex_relay_fnc_isRelayUsable] call autotest_fnc_check;
        [_tower, [["radio", "acre_prc152_id_9999"]]] call acrex_relay_fnc_updateRelay;
        ["relay radio unknown to ACRE2: not usable", [[_tower] call _fnc_relay, "acre_prc152_id_999", "acre_prc152_id_998"] call acrex_relay_fnc_isRelayUsable, false] call autotest_fnc_checkEqual;
        [_tower, [["radio", ""]]] call acrex_relay_fnc_updateRelay;

        // review 2: adding again (init field on JIP) keeps id and on/off state
        [_tower, false] call acrex_relay_fnc_setRelayActive;
        [_tower, [["height", 30]]] call acrex_relay_fnc_addRelay;
        _relay = [_tower] call _fnc_relay;
        ["adding again: same id, still off, new height", [_relay get "id", _relay get "active", _relay get "height"], [_id, false, 30]] call autotest_fnc_checkEqual;
        ["adding again: rack object kept", _relay get "rackObject", _tower getVariable ["acrex_relay_rackObject", objNull]] call autotest_fnc_checkEqual;
        [_tower, true] call acrex_relay_fnc_setRelayActive;

        // destroyed tower: its rack object (and radios) go with it
        private _rackObject = _tower getVariable ["acrex_relay_rackObject", objNull];
        _tower setDamage [1, false];
        private _gone = [{ isNull _this }, 5, _rackObject] call autotest_fnc_waitFor;
        ["rack object deleted when the tower is destroyed", _gone] call autotest_fnc_check;
        ["destroyed relay not active", [_tower] call acrex_relay_fnc_isRelayActive, false] call autotest_fnc_checkEqual;

        deleteVehicle _tower;
        ["no relays left", [{ (call acrex_relay_fnc_getRelays) isEqualTo [] }, 5] call autotest_fnc_waitFor] call autotest_fnc_check;
    }, 120],

    ["Events, terminal actions, moved relay, removeRelay, settings check", {
        params ["_ctx"];
        autotest_relayEvents = [];
        private _handlers = ["added", "activeChanged", "removed", "destroyed"] apply {
            private _event = "acrex_relay_" + _x;
            [_event, [_event, compile format ["autotest_relayEvents pushBack ['%1', +_this]", _x]] call CBA_fnc_addEventHandler]
        };
        private _fnc_waitEvent = {
            [{ autotest_relayEvents findIf { _x isEqualTo _this } > -1 }, 5, _this] call autotest_fnc_waitFor
        };
        private _fnc_relay = { params ["_t"]; (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _t } param [0, createHashMap] };

        private _tower = createVehicle ["acrex_relay_medium", [4250, 5000, 0], [], 0, "CAN_COLLIDE"];
        private _ready = [{ !isNull (_this getVariable ["acrex_relay_rackObject", objNull]) }, 5, _tower] call autotest_fnc_waitFor;
        ["terminal within 5 s", _ready] call autotest_fnc_check;
        private _terminal = _tower getVariable ["acrex_relay_rackObject", objNull];
        private _id = ([_tower] call _fnc_relay) get "id";
        ["event added", ["added", [_tower, _id]] call _fnc_waitEvent, autotest_relayEvents] call autotest_fnc_check;
        ["terminal class", typeOf _terminal, "acrex_relay_terminal"] call autotest_fnc_checkEqual;
        ["terminal belongs to the relay", ([_tower] call _fnc_relay) get "ownRackObject", _terminal] call autotest_fnc_checkEqual;

        // ACE actions on the terminal, as ACE evaluates them
        private _compiled = [{ (str (ace_interact_menu_ActNamespace getOrDefault ["acrex_relay_terminal", []])) find "acrex_relay_check" > -1 }, 5] call autotest_fnc_waitFor;
        ["ACE class actions of the terminal compiled", _compiled] call autotest_fnc_check;
        private _target = _terminal;
        ["terminal: check offered", call compile getText (configOf _terminal >> "ACE_Actions" >> "ACE_MainActions" >> "acrex_relay_check" >> "condition")] call autotest_fnc_check;

        [_tower, false] call acrex_relay_fnc_setRelayActive;
        ["event activeChanged (off)", ["activeChanged", [_tower, false, _id]] call _fnc_waitEvent, autotest_relayEvents] call autotest_fnc_check;
        [_tower, true] call acrex_relay_fnc_setRelayActive;
        ["event activeChanged (on)", ["activeChanged", [_tower, true, _id]] call _fnc_waitEvent, autotest_relayEvents] call autotest_fnc_check;
        // only this relay's: that the one of the test before is gone can be noticed just now
        private _fnc_own = { autotest_relayEvents select { _id in (_x select 1) } };
        private _before = count call _fnc_own;
        [_tower, true] call acrex_relay_fnc_setRelayActive;
        uiSleep 0.5;
        ["already on: no event", count call _fnc_own, _before] call autotest_fnc_checkEqual;
        [_tower, [["active", false]]] call acrex_relay_fnc_updateRelay;
        ["updateRelay switches too", [_tower] call acrex_relay_fnc_isRelayActive, false] call autotest_fnc_checkEqual;
        [_tower, true] call acrex_relay_fnc_setRelayActive;

        // moved and turned, as Zeus does; lifted 5 m, so the attached terminal hangs in the air at first
        _tower setDir 90;
        _tower setPosASL ((getPosASL _tower) vectorAdd [200, 0, 5]);
        private _grounded = [{
            params ["_tower", "_terminal"];
            attachedTo _terminal isEqualTo _tower
            && { abs (((getPosASL _terminal) select 2) - getTerrainHeightASL getPosASL _terminal) < 0.1 }
            && { _terminal distance2D _tower < 6 }
        }, 5, [_tower, _terminal]] call autotest_fnc_waitFor;
        ["moved relay: terminal back on the ground at its foot", _grounded, [getPosASL _terminal, getPosASL _tower]] call autotest_fnc_check;

        // settings check: wrong ones are left out, the rest counts
        ["checkSettings keeps the valid ones",
            [[["height", 15], ["hight", 3], ["power", "much"], ["antenna", "NoSuchAntenna"], ["active", false]]] call acrex_relay_fnc_checkSettings,
            createHashMapFromArray [["height", 15], ["active", false]]] call autotest_fnc_checkEqual;
        private _given = createHashMapFromArray [["height", 15], ["id", 99]];
        [_tower, _given] call acrex_relay_fnc_addRelay;
        ["id can't be changed, height can", [([_tower] call _fnc_relay) get "id", ([_tower] call _fnc_relay) get "height"], [_id, 15]] call autotest_fnc_checkEqual;
        ["the caller's hashmap stays as it was", count _given, 2] call autotest_fnc_checkEqual;

        // no longer a relay: the terminal stays by default and is used again
        ["removeRelay accepted", [_tower] call acrex_relay_fnc_removeRelay] call autotest_fnc_check;
        uiSleep 2;
        ["terminal kept", alive _terminal] call autotest_fnc_check;
        ["event removed", ["removed", [_tower, _id]] call _fnc_waitEvent, autotest_relayEvents] call autotest_fnc_check;
        [_tower] call acrex_relay_fnc_addRelay;
        ["relay again: same terminal, same racks", [([_tower] call _fnc_relay) get "ownRackObject", ([_tower] call _fnc_relay) get "rackObject"], [_terminal, _terminal]] call autotest_fnc_checkEqual;
        private _id = ([_tower] call _fnc_relay) get "id";

        // with the second argument the terminal goes too, the tower stays
        [_tower, true] call acrex_relay_fnc_removeRelay;
        ["terminal deleted", [{ isNull _this }, 5, _terminal] call autotest_fnc_waitFor] call autotest_fnc_check;
        ["tower still there", alive _tower] call autotest_fnc_check;
        ["event removed again", ["removed", [_tower, _id]] call _fnc_waitEvent, autotest_relayEvents] call autotest_fnc_check;

        // destroyed, then deleted
        [_tower] call acrex_relay_fnc_addRelay;
        private _id2 = ([_tower] call _fnc_relay) get "id";
        _tower setDamage [1, false];
        ["event destroyed", ["destroyed", [_tower, _id2]] call _fnc_waitEvent, autotest_relayEvents] call autotest_fnc_check;
        uiSleep 2;
        ["destroyed only once", { (_x select 0) isEqualTo "destroyed" } count autotest_relayEvents, 1] call autotest_fnc_checkEqual;
        deleteVehicle _tower;
        ["deleted: event removed", ["removed", [objNull, _id2]] call _fnc_waitEvent, autotest_relayEvents] call autotest_fnc_check;
        ["relay list empty", acrex_relay_relays, []] call autotest_fnc_checkEqual;

        { _x call CBA_fnc_removeEventHandler } forEach _handlers;
        autotest_relayEvents = nil;
    }, 90],

    ["Racks wait until the player's machine is ready (joining player)", {
        ["this machine reported ready", player getVariable ["acrex_racks_ready", false]] call autotest_fnc_check;

        // as on a dedicated server: the player is listed, but ACRE2 isn't ready on their machine yet
        player setVariable ["acrex_racks_ready", false, true];
        private _tower = createVehicle ["acrex_relay_medium", [4300, 5200, 0], [], 0, "CAN_COLLIDE"];
        private _placed = [{ !isNull (_this getVariable ["acrex_relay_rackObject", objNull]) }, 5, _tower] call autotest_fnc_waitFor;
        ["terminal placed", _placed] call autotest_fnc_check;
        private _terminal = _tower getVariable ["acrex_relay_rackObject", objNull];
        uiSleep 7;
        ["not initialised while nobody is ready", [_terminal] call acre_api_fnc_areVehicleRacksInitialized, false] call autotest_fnc_checkEqual;
        ["relay doesn't work without its radio", ([_tower] call acrex_relay_fnc_getRelayStatus) get "works", false] call autotest_fnc_checkEqual;

        player setVariable ["acrex_racks_ready", true, true];
        private _radio = [{
            private _relay = (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _this } param [0, createHashMap];
            count _relay > 0 && { count ([_relay] call acrex_relay_fnc_getRelayRadios) == 1 }
        }, 15, _tower] call autotest_fnc_waitFor;
        ["ready: the relay gets its radio", _radio] call autotest_fnc_check;
        ["and works", ([_tower] call acrex_relay_fnc_getRelayStatus) get "works"] call autotest_fnc_check;

        // a rack that got lost: added again, once; nothing happens when all are there
        private _configurations = [["ACRE_VRC103", "Relay 1", "Relay", false, ["external"], [], "ACRE_PRC117F", [], []]];
        private _fnc_racks = { count ([_this] call acre_api_fnc_getVehicleRacks) };
        autotest_rackWarnings = [];
        private _handler = ["acrex_relay_rackRadiosMissing", { autotest_rackWarnings pushBack _this }] call CBA_fnc_addEventHandler;
        [_terminal, _configurations] call acrex_relay_fnc_fillRacks;
        uiSleep 3;
        ["rack is there: no second one", _terminal call _fnc_racks, 1] call autotest_fnc_checkEqual;
        _terminal setVariable ["acre_sys_rack_vehicleRacks", [], true];
        [_terminal, _configurations] call acrex_relay_fnc_fillRacks;
        ["rack missing: added", [{ (_this select 0) call (_this select 1) == 1 }, 8, [_terminal, _fnc_racks]] call autotest_fnc_waitFor] call autotest_fnc_check;
        uiSleep 22;
        ["still one after the check", _terminal call _fnc_racks, 1] call autotest_fnc_checkEqual;
        ["and it has its radio", autotest_rackWarnings, []] call autotest_fnc_checkEqual;
        ["acrex_relay_rackRadiosMissing", _handler] call CBA_fnc_removeEventHandler;

        [_tower, true] call acrex_relay_fnc_removeRelay;
        deleteVehicle _tower;
    }, 90],

    ["3DEN choices: mode, radio per rack, starting channel", {
        ["attributes of the medium relay", ["acrex_relay_mode", "acrex_relay_radio1", "acrex_relay_channel1", "acrex_relay_radio2"]
            apply { isClass (configFile >> "CfgVehicles" >> "acrex_relay_medium" >> "Attributes" >> _x) }, [true, true, true, false]] call autotest_fnc_checkEqual;
        ["attributes of the large relay", ["acrex_relay_mode", "acrex_relay_radio1", "acrex_relay_channel1", "acrex_relay_radio2", "acrex_relay_channel2", "acrex_relay_radio3", "acrex_relay_channel3"]
            select { !isClass (configFile >> "CfgVehicles" >> "acrex_relay_large" >> "Attributes" >> _x) }, []] call autotest_fnc_checkEqual;
        // every radio on offer is in the config list, and its rack takes it
        {
            private _radio = getText (_x >> "value");
            if (_radio isEqualTo "") then { continue };
            private _entry = configFile >> "acrex_relay_radios" >> _radio;
            [_radio + " is listed, with a rack ACRE2 knows", isClass _entry && { isClass (configFile >> "CfgAcreComponents" >> getText (_entry >> "rack")) }] call autotest_fnc_check;
        } forEach ("true" configClasses (configFile >> "CfgVehicles" >> "acrex_relay_large" >> "Attributes" >> "acrex_relay_radio2" >> "Values"));

        // as 3DEN sets them: on the server, before the relay starts
        private _tower = objNull;
        isNil {
            _tower = createVehicle ["acrex_relay_large", [4250, 5600, 0], [], 0, "CAN_COLLIDE"];
            _tower setVariable ["acrex_relay_mode", "tuned"];
            _tower setVariable ["acrex_relay_preset", "default2"];
            _tower setVariable ["acrex_relay_radio1", "ACRE_PRC152"];
            _tower setVariable ["acrex_relay_channel1", 4];
            _tower setVariable ["acrex_relay_radio2", "ACRE_PRC148"];
            _tower setVariable ["acrex_relay_channel2", 5];
            _tower setVariable ["acrex_relay_radio3", ""];
        };
        private _fnc_relay = { params ["_t"]; (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _t } param [0, createHashMap] };
        private _ready = [{
            params ["_t", "_fnc"];
            private _r = [_t] call _fnc;
            count _r > 0 && { count ([_r] call acrex_relay_fnc_getRelayRadios) == 2 } && {
                private _terminal = _t getVariable ["acrex_relay_rackObject", objNull];
                count (_terminal getVariable ["acrex_relay_channelsDone", []]) == 2
            }
        }, 60, [_tower, _fnc_relay]] call autotest_fnc_waitFor;
        ["two radios on their channels within 60 s", _ready] call autotest_fnc_check;
        if (!_ready) exitWith { deleteVehicle _tower };

        private _relay = [_tower] call _fnc_relay;
        private _radios = [_relay] call acrex_relay_fnc_getRelayRadios;
        private _classes = _radios apply { [_x] call acre_api_fnc_getBaseRadio };
        _classes sort true;
        ["the chosen radios, nothing in the third rack", _classes, ["ACRE_PRC148", "ACRE_PRC152"]] call autotest_fnc_checkEqual;
        ["mode", _relay get "mode", "tuned"] call autotest_fnc_checkEqual;

        private _p152 = _radios select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC152" } select 0;
        private _p148 = _radios select { ([_x] call acre_api_fnc_getBaseRadio) == "ACRE_PRC148" } select 0;
        ["starting channels", [_p152, _p148] apply { [_x] call acre_api_fnc_getRadioChannel }, [4, 5]] call autotest_fnc_checkEqual;
        private _fnc_f = { ([_this, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "frequencyTX" };
        private _wanted152 = ["ACRE_PRC152", "default2", 4, "frequencyTX"] call acre_api_fnc_getPresetChannelField;
        ["the preset counts", _p152 call _fnc_f, _wanted152] call autotest_fnc_checkEqual;

        // each frequency goes over its own radio, with its own power
        uiSleep 1;
        private _fnc_forward = { [_relay, _this, "acre_prc152_id_999", "acre_prc152_id_998"] call acrex_relay_fnc_getForwardRadio };
        ["frequency of radio 1", (_p152 call _fnc_f) call _fnc_forward, _p152] call autotest_fnc_checkEqual;
        ["frequency of radio 2", (_p148 call _fnc_f) call _fnc_forward, _p148] call autotest_fnc_checkEqual;
        ["another frequency: not forwarded", isNil { 59.375 call _fnc_forward }] call autotest_fnc_check;
        ["own radio transmits: not forwarded", isNil { [_relay, _p152 call _fnc_f, "acre_prc152_id_999", _p148] call acrex_relay_fnc_getForwardRadio }] call autotest_fnc_check;
        private _fnc_power = { (([_this, "getCurrentChannelData"] call acre_sys_data_fnc_dataEvent) getVariable "power") * (_relay get "powerFactor") };
        ["power of the radio that forwards", [_relay, _p148] call acrex_relay_fnc_getRelayPower, _p148 call _fnc_power] call autotest_fnc_checkEqual;

        private _status = [_tower] call acrex_relay_fnc_getRelayStatus;
        private _forwards = (_status get "forwards") apply { _x select 0 };
        ["status: both frequencies", [_p152 call _fnc_f, _p148 call _fnc_f] select { !(_x in _forwards) }, []] call autotest_fnc_checkEqual;
        private _finding = [_tower, 3] call acrex_relay_fnc_getRelayFindings;
        ["check relay lists the frequencies", ((_p152 call _fnc_f) toFixed 4) in (_finding select 1), _finding] call autotest_fnc_check;

        // one radio off: its frequency is gone, the other stays
        [_p152, "setOnOffState", 0] call acre_sys_data_fnc_dataEvent;
        ["radio 1 off: its frequency is not forwarded", isNil { (_p152 call _fnc_f) call _fnc_forward }] call autotest_fnc_check;
        ["radio 1 off: radio 2 still forwards", (_p148 call _fnc_f) call _fnc_forward, _p148] call autotest_fnc_checkEqual;
        ["radio 1 off: the relay works", ([_tower] call acrex_relay_fnc_getRelayStatus) get "works"] call autotest_fnc_check;
        ["radio 1 off: finding", ([_tower, 1] call acrex_relay_fnc_getRelayFindings) select 1, format [localize "STR_acrex_relay_finding_radiosOn", 1, 2]] call autotest_fnc_checkEqual;
        [_p152, "setOnOffState", 1] call acre_sys_data_fnc_dataEvent;

        // a channel changed by a player stays
        [_p152, 7] call acre_api_fnc_setRadioChannel;
        private _terminal = _tower getVariable ["acrex_relay_rackObject", objNull];
        ["all channels set", [_terminal] call acrex_relay_fnc_setRackChannels] call autotest_fnc_check;
        ["a player's channel stays", [_p152] call acre_api_fnc_getRadioChannel, 7] call autotest_fnc_checkEqual;

        // simple: everything in the range, also with the same radios
        [_tower, [["mode", "simple"]]] call acrex_relay_fnc_updateRelay;
        _relay = [_tower] call _fnc_relay;
        ["simple: 59.375 MHz forwarded", !isNil { 59.375 call _fnc_forward }] call autotest_fnc_check;
        ["simple: 2400 MHz not", isNil { 2400 call _fnc_forward }] call autotest_fnc_check;
        ["simple: status", ([_tower] call acrex_relay_fnc_getRelayStatus) get "forwards", [[30, 512]]] call autotest_fnc_checkEqual;

        // settings
        ["unknown mode is left out", [[["mode", "open"], ["height", 9]]] call acrex_relay_fnc_checkSettings, createHashMapFromArray [["height", 9]]] call autotest_fnc_checkEqual;
        [_tower, true] call acrex_relay_fnc_removeRelay;
        deleteVehicle _tower;

        // no radio at all: Simple forwards everything, Tuned nothing
        private _mast = createVehicle ["Land_TTowerSmall_1_F", [4250, 5800, 0], [], 0, "CAN_COLLIDE"];
        [_mast] call acrex_relay_fnc_addRelay;
        _relay = [_mast] call _fnc_relay;
        ["no radio, simple: every frequency", 2400 call _fnc_forward, ""] call autotest_fnc_checkEqual;
        ["no radio, simple: works", ([_mast] call acrex_relay_fnc_getRelayStatus) get "works"] call autotest_fnc_check;
        [_mast, [["mode", "tuned"]]] call acrex_relay_fnc_updateRelay;
        _relay = [_mast] call _fnc_relay;
        ["no radio, tuned: nothing", isNil { 59.375 call _fnc_forward }] call autotest_fnc_check;
        _status = [_mast] call acrex_relay_fnc_getRelayStatus;
        ["no radio, tuned: status", [_status get "works", _status get "forwards"], [false, []]] call autotest_fnc_checkEqual;
        ["no radio, tuned: check relay says why", [_mast, 3] call acrex_relay_fnc_getRelayFindings, [false, localize "STR_acrex_relay_finding_tunedNoRadio"]] call autotest_fnc_checkEqual;
        deleteVehicle _mast;

        // channels nobody should enter: 0, a fraction, more than the radio has
        private _odd = objNull;
        isNil {
            _odd = createVehicle ["acrex_relay_large", [4250, 6000, 0], [], 0, "CAN_COLLIDE"];
            _odd setVariable ["acrex_relay_channel1", 0];
            _odd setVariable ["acrex_relay_radio2", "ACRE_PRC152"];
            _odd setVariable ["acrex_relay_channel2", 2.5];
            _odd setVariable ["acrex_relay_radio3", "ACRE_PRC148"];
            _odd setVariable ["acrex_relay_channel3", 20000];
        };
        private _set = [{ count ((_this getVariable ["acrex_relay_rackObject", objNull]) getVariable ["acrex_relay_channelsDone", []]) == 3 }, 60, _odd] call autotest_fnc_waitFor;
        ["odd channels: all three set within 60 s", _set] call autotest_fnc_check;
        if (_set) then {
            private _last = -1;
            private _channels = ["ACRE_PRC117F", "ACRE_PRC152", "ACRE_PRC148"] apply {
                private _class = _x;
                private _radio = ([[_odd] call _fnc_relay] call acrex_relay_fnc_getRelayRadios) select { ([_x] call acre_api_fnc_getBaseRadio) == _class } select 0;
                _last = count ([_radio, "getState", "channels"] call acre_sys_data_fnc_dataEvent);
                [_radio] call acre_api_fnc_getRadioChannel
            };
            ["0 is channel 1, 2.5 is 2, too high is the last one", _channels, [1, 2, _last]] call autotest_fnc_checkEqual;
        };
        [_odd, true] call acrex_relay_fnc_removeRelay;
        deleteVehicle _odd;
        ["no relays left", [{ (call acrex_relay_fnc_getRelays) isEqualTo [] }, 5] call autotest_fnc_waitFor] call autotest_fnc_check;
    }, 200]
]
