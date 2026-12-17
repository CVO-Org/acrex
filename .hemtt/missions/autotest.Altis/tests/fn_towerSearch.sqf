/*
* Author: Zorn
* Suite: how long it takes to find the known radio towers on Altis, in which ways, and what is around their feet. Numbers for the
* connector boxes (design.md, "Towers and the connector box"); the only thing it checks is that the fast way finds them all.
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* [["towerSearch"]] spawn autotest_fnc_runAll;
*
* Public: No
*/

#define MODELS ["ttowerbig_1_f.p3d", "ttowerbig_2_f.p3d", "ttowersmall_1_f.p3d", "ttowersmall_2_f.p3d", "communication_f.p3d"]
#define CLASSES ["Land_TTowerBig_1_F", "Land_TTowerBig_2_F", "Land_TTowerSmall_1_F", "Land_TTowerSmall_2_F", "Land_Communication_F"]
#define TILE 2048

[
    ["The towers of the map: every object, by kind of map object, by class", {
        params ["_ctx"];
        private _center = [worldSize / 2, worldSize / 2, 0];
        private _radius = worldSize / sqrt 2;
        private _fnc_known = { _this select { toLowerANSI (getModelInfo _x select 0) in MODELS } };
        private _fnc_count = { private _towers = _this; MODELS apply { private _model = _x; { toLowerANSI (getModelInfo _x select 0) isEqualTo _model } count _towers } };

        // the truth: every terrain object, tile by tile
        private _all = [];
        private _objects = 0;
        private _times = [];
        private _half = TILE / 2;
        for "_x1" from _half to worldSize step TILE do {
            for "_y1" from _half to worldSize step TILE do {
                isNil {
                    private _start = diag_tickTime;
                    private _found = nearestTerrainObjects [[_x1, _y1, 0], [], _half * sqrt 2, false, true];
                    { _all pushBackUnique _x } forEach (_found call _fnc_known);
                    _objects = _objects + count _found;
                    _times pushBack (1000 * (diag_tickTime - _start));
                };
                uiSleep 0.01;
            };
        };
        private _sum = 0;
        { _sum = _sum + _x } forEach _times;
        [format ["every object, %1 tiles of %2 m: %3 objects looked at (some twice), %4 ms together, at most %5 ms for one tile, %6 towers %7 of %8", count _times, TILE, _objects, _sum toFixed 0, (selectMax _times) toFixed 1, count _all, _all call _fnc_count, MODELS]] call autotest_fnc_log;

        // by kind of map object, over the whole map at once
        private _best = [];
        {
            private _types = _x;
            private _towers = [];
            private _found = [];
            private _ms = 0;
            isNil {
                private _start = diag_tickTime;
                _found = nearestTerrainObjects [_center, _types, _radius, false, true];
                _towers = _found call _fnc_known;
                _ms = 1000 * (diag_tickTime - _start);
            };
            [format ["kind %1: %2 ms, %3 objects, %4 of %5 towers, %6", _types, _ms toFixed 1, count _found, count _towers, count _all, _towers call _fnc_count]] call autotest_fnc_log;
            if (count _towers > count _best) then { _best = _towers };
        } forEach [["TRANSMITTER"], ["TRANSMITTER", "POWER LINES", "VIEW-TOWER"], ["HOUSE", "BUILDING"]];

        // by config class, which the game also finds on the terrain when the model has one
        private _byClass = [];
        private _ms = 0;
        isNil {
            private _start = diag_tickTime;
            _byClass = nearestObjects [_center, CLASSES, _radius, true];
            _ms = 1000 * (diag_tickTime - _start);
        };
        [format ["by class: %1 ms, %2 towers, %3", _ms toFixed 1, count _byClass, _byClass call _fnc_count]] call autotest_fnc_log;
        if (count _byClass > count _best) then { _best = _byClass };

        private _placed = createVehicle ["Land_TTowerBig_1_F", [14640, 16800, 0], [], 0, "CAN_COLLIDE"];
        private _mission = [];
        isNil {
            private _start = diag_tickTime;
            { _mission append (allMissionObjects _x) } forEach CLASSES;
            _ms = 1000 * (diag_tickTime - _start);
        };
        [format ["placed in the mission, by class: %1 ms, %2", _ms toFixed 2, _mission]] call autotest_fnc_log;
        deleteVehicle _placed;

        ["there are towers on the map", count _all > 0, count _all] call autotest_fnc_check;
        ["one of the fast ways finds all of them", count (_all - _best), 0] call autotest_fnc_checkEqual;
        _ctx set ["towers", _all];
    }, 180],

    ["Their feet: size, slope, what stands around them", {
        params ["_ctx"];
        private _towers = _ctx getOrDefault ["towers", []];
        {
            private _model = _x;
            private _of = _towers select { toLowerANSI (getModelInfo _x select 0) isEqualTo _model };
            [format ["%1: %2 on the map", _model, count _of]] call autotest_fnc_log;
            {
                private _tower = _x;
                private _pos = getPosASL _tower;
                // the ground around the tower, and the first 8 directions in which a point 30 cm above it is free
                private _free = [];
                {
                    private _dir = _x;
                    private _distance = [1.5, 2, 2.5, 3, 3.5, 4, 5, 6] findIf {
                        private _at = _tower getPos [_x, (getDir _tower) + _dir];
                        private _asl = AGLToASL [_at select 0, _at select 1, 0.3];
                        lineIntersectsSurfaces [_asl vectorAdd [0, 0, 1.2], _asl, objNull, objNull, true, 1, "GEOM", "NONE"] isEqualTo []
                        && { lineIntersectsSurfaces [_asl vectorAdd [-0.4, 0, 0], _asl vectorAdd [0.4, 0, 0], objNull, objNull, true, 1, "GEOM", "NONE"] isEqualTo [] }
                        && { lineIntersectsSurfaces [_asl vectorAdd [0, -0.4, 0], _asl vectorAdd [0, 0.4, 0], objNull, objNull, true, 1, "GEOM", "NONE"] isEqualTo [] }
                    };
                    _free pushBack _distance;
                } forEach [0, 45, 90, 135, 180, 225, 270, 315];
                [format ["  %1 | class '%2', foot %3 m above the ground, slope %4, box %5, free from step %6, alive %7, hidden %8, around it %9",
                    _pos apply { round _x }, typeOf _tower, ((_pos select 2) - getTerrainHeightASL _pos) toFixed 2, (acos ((surfaceNormal _pos) select 2)) toFixed 0,
                    (boundingBoxReal _tower select [0, 2]) apply { _x apply { round (10 * _x) / 10 } }, _free, alive _tower, isObjectHidden _tower,
                    ((nearestTerrainObjects [_tower, [], 8, false, true]) - [_tower]) apply { getModelInfo _x select 0 }
                ]] call autotest_fnc_log;
            } forEach (_of select [0, 5]);
        } forEach MODELS;
    }, 120],

    ["Small boxes of the base game that could be the connector box", {
        private _classes = "getNumber (_x >> 'scope') == 2 && { getNumber (_x >> 'isUAV') == 0 }" configClasses (configFile >> "CfgVehicles");
        private _words = ["box", "switch", "electr", "power", "meter", "cabinet", "terminal", "router", "antenna", "connector", "transfer", "kasten"];
        {
            private _name = toLowerANSI configName _x;
            if (_words findIf { _x in _name } == -1 || { !(_name find "land_" == 0) }) then { continue };
            private _object = createVehicleLocal [configName _x, [14640, 16900, 0], [], 0, "CAN_COLLIDE"];
            (boundingBoxReal _object) params ["_min", "_max"];
            private _size = _max vectorDiff _min;
            deleteVehicle _object;
            if (selectMax _size > 1.4 || { selectMin _size < 0.05 }) then { continue };
            [format ["%1 | %2 | %3 m | %4 | %5 %6", configName _x, getText (_x >> "displayName"), _size apply { _x toFixed 2 }, getText (_x >> "model"), configSourceMod _x, configSourceAddonList _x]] call autotest_fnc_log;
        } forEach _classes;
        ["list written", true] call autotest_fnc_check;
    }, 120]
]
