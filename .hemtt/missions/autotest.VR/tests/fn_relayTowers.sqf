/*
* Author: Zorn
* Suite: relay tower module (issue #32).
* Checks the tower list, and puts a cabinet on a placed tower like the module does: it becomes a relay with its racks and
* goes when the tower is destroyed. Towers without a measured place are skipped. Terrain towers need a real terrain.
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* [["relayTowers"]] spawn autotest_fnc_runAll;
*
* Public: No
*/

[
    ["Config: module and tower list", {
        private _module = configFile >> "CfgVehicles" >> "acrex_relay_towers_module";
        ["module scope / scopeCurator", [getNumber (_module >> "scope"), getNumber (_module >> "scopeCurator")], [2, 2]] call autotest_fnc_checkEqual;
        {
            private _name = configName _x;
            [_name + ": antenna class known to ACRE2", isClass (configFile >> "CfgAcreComponents" >> getText (_x >> "antenna"))] call autotest_fnc_check;
            [_name + ": model given", getText (_x >> "model") isNotEqualTo ""] call autotest_fnc_check;
            [_name + ": racks and mounting known", getNumber (_x >> "racks") in [1, 2, 3, 4, 5] && { getText (_x >> "mounting") in ["ground", "post", "mast", "none"] }] call autotest_fnc_check;
            [_name + ": place is empty or [x, y, z]", count getArray (_x >> "cabinetPosition") in [0, 3]] call autotest_fnc_check;
        } forEach ("configName _x != 'base'" configClasses (configFile >> "acrex_relay_towers_towers"));
    }],

    ["No known tower nearby: nothing is placed", {
        ["no tower found", isNull ([[4250, 3400, 0], 20] call acrex_relay_towers_fnc_findTower)] call autotest_fnc_check;
    }],

    ["Cabinet on a placed tower is a relay until the tower falls", {
        private _position = [4250, 3400, 0];
        private _tower = createVehicle ["Land_TTowerBig_1_F", _position, [], 0, "CAN_COLLIDE"];
        private _config = [_tower] call acrex_relay_towers_fnc_getTowerConfig;
        ["tower is known by its model", !isNull _config] call autotest_fnc_check;
        if (getArray (_config >> "cabinetPosition") isEqualTo []) exitWith {
            deleteVehicle _tower;
            ["place of the cabinet not measured yet"] call autotest_fnc_skip;
        };

        ["found by the module's search", [_position, 50] call acrex_relay_towers_fnc_findTower, _tower] call autotest_fnc_checkEqual;

        private _cabinet = [_tower, ["prc117f", "prc152", ""]] call acrex_relay_towers_fnc_addCabinet;
        ["cabinet placed", !isNull _cabinet] call autotest_fnc_check;
        ["a tower with a cabinet is not taken twice", isNull ([_position, 50] call acrex_relay_towers_fnc_findTower)] call autotest_fnc_check;

        private _status = [_cabinet] call acrex_relay_fnc_getRelayStatus;
        private _top = (getPosASL _cabinet select 2) + (_status getOrDefault ["height", 0]) - (getPosASL _tower select 2);
        ["antenna height counts from the tower's foot", round _top, getNumber (_config >> "antennaHeight")] call autotest_fnc_checkEqual;

        private _racks = [{ count ([_this select 0] call acre_api_fnc_getVehicleRacks) == 2 }, 30, [_cabinet]] call autotest_fnc_waitFor;
        ["two racks within 30 s", _racks] call autotest_fnc_check;
        private _works = [{ ([_this select 0] call acrex_relay_fnc_getRelayStatus) getOrDefault ["works", false] }, 30, [_cabinet]] call autotest_fnc_waitFor;
        ["relay works within 30 s", _works] call autotest_fnc_check;

        _tower setDamage 1;
        private _gone = [{ isNull (_this select 0) }, 10, [_cabinet]] call autotest_fnc_waitFor;
        ["cabinet gone within 10 s after the tower was destroyed", _gone] call autotest_fnc_check;
        deleteVehicle _tower;
    }, 120],

    ["Every radio tower gets its cabinet", {
        {
            _x params ["_class", "_expected"];
            private _tower = createVehicle [_class, [4250, 3400, 0], [], 0, "CAN_COLLIDE"];
            private _config = [_tower] call acrex_relay_towers_fnc_getTowerConfig;
            private _cabinet = [_tower, ["prc117f"]] call acrex_relay_towers_fnc_addCabinet;
            [_class + ": racks", _cabinet getVariable ["acrex_housings_racks", 0], _expected] call autotest_fnc_checkEqual;
            private _offset = (_tower worldToModel ASLToAGL getPosASL _cabinet) distance getArray (_config >> "cabinetPosition");
            [_class + ": at its place", _offset < 0.05] call autotest_fnc_check;
            deleteVehicle _cabinet;
            deleteVehicle _tower;
            uiSleep 0.2;
        } forEach [
            ["Land_TTowerBig_1_F", 3],
            ["Land_TTowerBig_2_F", 3],
            ["Land_TTowerSmall_1_F", 1],
            ["Land_TTowerSmall_2_F", 1],
            ["Land_Communication_F", 3]
        ];
    }, 60],

    ["Small radio tower: cabinet with one rack, hanging on the mast", {
        private _tower = createVehicle ["Land_TTowerSmall_1_F", [4250, 3400, 0], [], 0, "CAN_COLLIDE"];
        private _cabinet = [_tower, ["", "prc152", "prc117f"]] call acrex_relay_towers_fnc_addCabinet;
        ["cabinet placed", typeOf _cabinet, "acrex_relay_towers_cabinet"] call autotest_fnc_checkEqual;
        private _hidden = [{ (_this select 0) animationSourcePhase "ground" == 1 && { (_this select 0) animationSourcePhase "bracket_1" == 0 } }, 5, [_cabinet]] call autotest_fnc_waitFor;
        ["feet hidden, bracket shown", _hidden] call autotest_fnc_check;
        ["it stands at the tower", _cabinet distance2D _tower < 1] call autotest_fnc_check;

        private _works = [{ ([_this select 0] call acrex_relay_fnc_getRelayStatus) getOrDefault ["works", false] }, 30, [_cabinet]] call autotest_fnc_waitFor;
        ["relay works within 30 s", _works] call autotest_fnc_check;
        ["one rack, for the first radio", count ([_cabinet] call acre_api_fnc_getVehicleRacks), 1] call autotest_fnc_checkEqual;

        deleteVehicle _cabinet;
        deleteVehicle _tower;
    }, 60],

    ["Racks and mounting set in the module", {
        private _tower = createVehicle ["Land_TTowerSmall_1_F", [4250, 3400, 0], [], 0, "CAN_COLLIDE"];
        // only the size that is set is there, also for a bullet or a hand: a ray from the front, at the height of the top rack
        private _fnc_hit = {
            params ["_cabinet", "_height"];
            private _from = _cabinet modelToWorldWorld [0, 1, _height];
            private _to = _cabinet modelToWorldWorld [0, -0.1, _height];
            (lineIntersectsSurfaces [_from, _to, objNull, objNull, true, -1, "FIRE", "GEOM"]) findIf { _x select 2 == _cabinet } > -1
        };
        {
            private _racks = _x;
            private _radios = ["prc117f", "prc152", "prc148", "prc117f", "prc152"];
            private _cabinet = [_tower, _radios, true, "", "gray", "light", _racks, "none"] call acrex_relay_towers_fnc_addCabinet;
            private _shown = [{
                params ["_cabinet", "_racks"];
                [1, 2, 3, 4, 5] findIf { (_cabinet animationSourcePhase format ["size_%1", _x] == 0) != (_x == _racks) } == -1
            }, 5, [_cabinet, _racks]] call autotest_fnc_waitFor;
            [format ["%1 racks: only this size shows", _racks], _shown] call autotest_fnc_check;
            private _hidden = ["ground", "bracket_1", "bracket_2", "bracket_3", "bracket_4", "bracket_5"] findIf { _cabinet animationSourcePhase _x != 1 } == -1;
            [format ["%1 racks, mounting none: feet and brackets hidden", _racks], _hidden] call autotest_fnc_check;
            [format ["%1 racks: radios", _racks], count (_cabinet getVariable ["acrex_housings_radioModels", createHashMap]), _racks] call autotest_fnc_checkEqual;
            uiSleep 0.5;
            private _top = 0.1 + 0.5 + 0.3 * (_racks - 1);
            [format ["%1 racks: solid at the top", _racks], [_cabinet, _top - 0.06] call _fnc_hit] call autotest_fnc_check;
            [format ["%1 racks: nothing solid above", _racks], !([_cabinet, _top + 0.25] call _fnc_hit)] call autotest_fnc_check;
            deleteVehicle _cabinet;
            uiSleep 0.2;
        } forEach [1, 2, 3, 4, 5];

        // on its own post: the box and the radio go up, their old place is free
        private _cabinet = [_tower, ["prc117f"], true, "", "gray", "light", 1, "post"] call acrex_relay_towers_fnc_addCabinet;
        uiSleep 1;
        ["post: shown, lifted", [_cabinet animationSourcePhase "post_1", _cabinet animationSourcePhase "lift"], [0, 1]] call autotest_fnc_checkEqual;
        ["post: solid where the box is now", [_cabinet, 0.95 + 0.5] call _fnc_hit] call autotest_fnc_check;
        ["post: nothing solid where it was", !([_cabinet, 0.4] call _fnc_hit)] call autotest_fnc_check;
        private _radio = (_cabinet getVariable ["acrex_housings_radioModels", createHashMap]) getOrDefault [1, objNull];
        private _height = (getPosWorld _radio select 2) - (getPosASL _cabinet select 2);
        ["post: the radio is in the lifted box", _height > 0.95 && { _height < 1.55 }] call autotest_fnc_check;
        deleteVehicle _cabinet;
        deleteVehicle _tower;
    }, 60]
]
