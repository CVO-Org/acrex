/*
* Author: Zorn
* Finds the test positions around the placed relays and publishes them (server, scheduled):
* for each relay two points A and B on the ground that see the relay's antenna but not each other - the terrain
* between them blocks the direct path. Deterministic: the same points every start.
* Publishes:
*   mptest_points - [[key, label, position ATL], ...] (teleport targets)
*   mptest_pairs  - [[relay object, key A, key B, label], ...] (signal checks)
*   mptest_candidates - hash map (server only): key -> all points that see the antenna, ASL at eye height
* and logs what the terrain check found (test R03).
*
* Arguments:
* 0: Relays: [[object, key, label, radii in m], ...] <ARRAY>
* 1: Base position ATL <ARRAY>
* 2: Speaker station <OBJECT>
*
* Return Value:
* None
*
* Example:
* [[[relay_medium, "medium", "Medium", [1200, 1800, 2400]]], _base, _station] spawn mptest_fnc_survey;
*
* Public: No
*/

#define EYE 1.5

params ["_relays", "_base", "_station"];

private _points = [
    ["base",    "Basis",                _base],
    ["station", "Lautsprecher-Station", (getPosATL _station) vectorAdd [3, 0, 0]]
];
private _pairs = [];
mptest_candidates = createHashMap;

private _fnc_ground = {
    params ["_pos2D"];
    [_pos2D select 0, _pos2D select 1, getTerrainHeightASL _pos2D + EYE]
};

{
    _x params ["_object", "_key", "_label", "_radii"];

    // the relay as the addon sees it: antenna at object position + height
    private _relay = (call acrex_relay_fnc_getRelays) select { (_x get "object") isEqualTo _object } param [0, createHashMap];
    private _height = _relay getOrDefault ["height", 10];
    private _antenna = (getPosASL _object) vectorAdd [0, 0, _height];

    // next to the terminal at the tower foot
    private _rackObject = _object getVariable ["acrex_relay_rackObject", _object];
    private _towerPos = (getPosATL _rackObject) vectorAdd [2, 2, 0];
    _towerPos set [2, 0];
    _points pushBack [_key + "_tower", _label + "-Turm", _towerPos];

    // candidates on a ring: dry, not too steep, inside the map, see the antenna
    private _candidates = [];
    {
        private _radius = _x;
        for "_angle" from 0 to 345 step 15 do {
            private _pos2D = _object getPos [_radius, _angle];
            if ( (_pos2D select 0) < 100 || { (_pos2D select 1) < 100 } || { (_pos2D select 0) > worldSize - 100 } || { (_pos2D select 1) > worldSize - 100 } ) then { continue };
            if ( surfaceIsWater _pos2D ) then { continue };
            if ( getTerrainHeightASL _pos2D < 3 ) then { continue };
            if ( ((surfaceNormal _pos2D) select 2) < 0.9 ) then { continue };
            private _ground = [_pos2D] call _fnc_ground;
            if ( terrainIntersectASL [_ground, _antenna] ) then { continue };
            _candidates pushBack [_ground, _angle, _radius];
        };
    } forEach _radii;

    mptest_candidates set [_key, _candidates apply { _x select 0 }];

    // a pair that can't see each other: at eye height and 3 m higher, at least 1.5 km apart
    private _pair = [];
    {
        private _a = _x;
        {
            private _b = _x;
            private _angleDiff = abs ((_a select 1) - (_b select 1));
            if ( _angleDiff < 60 || { _angleDiff > 300 } ) then { continue };
            if ( ((_a select 0) distance2D (_b select 0)) < 1500 ) then { continue };
            if !( terrainIntersectASL [_a select 0, _b select 0] ) then { continue };
            if !( terrainIntersectASL [(_a select 0) vectorAdd [0, 0, 3], (_b select 0) vectorAdd [0, 0, 3]] ) then { continue };
            _pair = [_a, _b];
            break;
        } forEach (_candidates select [_forEachIndex + 1]);
        if ( _pair isNotEqualTo [] ) then { break };
    } forEach _candidates;

    if ( _pair isEqualTo [] ) then {
        ["R03", "FAIL", format ["terrain %1 | no pair of points behind terrain found (%2 points see the antenna) - test points fall back to the ring", _label, count _candidates]] call mptest_fnc_log;
        private _fallback = (_radii select 0);
        _pair = [0, 180] apply { [[_object getPos [_fallback, _x]] call _fnc_ground, _x, _fallback] };
    } else {
        ["R03", "PASS", format ["terrain %1 | A and B see the antenna (%2 m above ground) but not each other, %3 points checked",
            _label, _height, count _candidates]] call mptest_fnc_log;
    };

    _pair params ["_a", "_b"];
    {
        _x params ["_point", "_suffix"];
        _point params ["_posASL", "_angle", "_radius"];
        private _posATL = ASLToATL _posASL;
        _posATL set [2, 0];
        _points pushBack [_key + "_" + toLower _suffix, format ["%1 %2", _label, _suffix], _posATL];
        ["R03", "INFO", format ["point %1 %2 | %3 at %4 deg, %5 m from the relay, terrain %6 m ASL", _label, _suffix,
            _posATL apply { round _x }, _angle, _radius, round getTerrainHeightASL _posATL]] call mptest_fnc_log;
    } forEach [[_a, "A"], [_b, "B"]];
    ["R03", "INFO", format ["pair %1 | A-B %2 m apart, direct line blocked by terrain: %3", _label,
        round ((_a select 0) distance2D (_b select 0)), terrainIntersectASL [_a select 0, _b select 0]]] call mptest_fnc_log;

    _pairs pushBack [_object, _key + "_a", _key + "_b", _label];
} forEach _relays;

missionNamespace setVariable ["mptest_points", _points, true];
missionNamespace setVariable ["mptest_pairs", _pairs, true];
