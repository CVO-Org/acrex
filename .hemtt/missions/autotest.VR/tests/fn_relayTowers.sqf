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
            [_name + ": cabinet class known", isClass (configFile >> "CfgVehicles" >> getText (_x >> "cabinet"))] call autotest_fnc_check;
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
            [_class + ": cabinet", typeOf _cabinet, _expected] call autotest_fnc_checkEqual;
            private _offset = (_tower worldToModel ASLToAGL getPosASL _cabinet) distance getArray (_config >> "cabinetPosition");
            [_class + ": at its place", _offset < 0.05] call autotest_fnc_check;
            deleteVehicle _cabinet;
            deleteVehicle _tower;
            uiSleep 0.2;
        } forEach [
            ["Land_TTowerBig_1_F", "acrex_relay_towers_cabinet"],
            ["Land_TTowerBig_2_F", "acrex_relay_towers_cabinet"],
            ["Land_TTowerSmall_1_F", "acrex_relay_towers_mast_cabinet"],
            ["Land_TTowerSmall_2_F", "acrex_relay_towers_mast_cabinet"],
            ["Land_Communication_F", "acrex_relay_towers_cabinet"]
        ];
    }, 60],

    ["Small radio tower: mast cabinet without post, one radio", {
        private _tower = createVehicle ["Land_TTowerSmall_1_F", [4250, 3400, 0], [], 0, "CAN_COLLIDE"];
        private _cabinet = [_tower, ["", "prc152", "prc117f"]] call acrex_relay_towers_fnc_addCabinet;
        ["mast cabinet placed", typeOf _cabinet, "acrex_relay_towers_mast_cabinet"] call autotest_fnc_checkEqual;
        private _hidden = [{ (_this select 0) animationSourcePhase "post" == 1 }, 5, [_cabinet]] call autotest_fnc_waitFor;
        ["its post is hidden", _hidden] call autotest_fnc_check;
        ["it stands at the tower", _cabinet distance2D _tower < 1] call autotest_fnc_check;

        private _works = [{ ([_this select 0] call acrex_relay_fnc_getRelayStatus) getOrDefault ["works", false] }, 30, [_cabinet]] call autotest_fnc_waitFor;
        ["relay works within 30 s", _works] call autotest_fnc_check;
        ["one rack, for the first radio", count ([_cabinet] call acre_api_fnc_getVehicleRacks), 1] call autotest_fnc_checkEqual;

        deleteVehicle _cabinet;
        deleteVehicle _tower;
    }, 60]
]
