#include "..\script_component.hpp"

/*
* Author: Zorn
* Finds three relay sites on the current map from terrain samples every 100 m: the highest point (large relay),
* the highest point at least 3 km from it (medium), and the deepest valley - lowest compared with the mean of the
* 600 m around it - at least 1.5 km from both (medium). Slow in the scheduler: call it unscheduled.
*
* Arguments:
* None
*
* Return Value:
* [[class, [x, y], description], ...] <ARRAY>
*
* Example:
* private _sites = []; isNil { _sites = call acrex_debug_fnc_coverageFindSites };
*
* Public: Yes
*/

private _step = 100;
private _n = floor (worldSize / _step);
private _h = [];
for "_i" from 0 to _n do {
    private _row = [];
    for "_j" from 0 to _n do { _row pushBack (getTerrainHeightASL [_i * _step, _j * _step]) };
    _h pushBack _row;
};

// highest point
private _land = [];
for "_i" from 3 to _n - 3 do {
    for "_j" from 3 to _n - 3 do {
        private _z = (_h select _i) select _j;
        if (_z > 5) then { _land pushBack [_i, _j, _z] };
    };
};
private _sorted = [_land, [], { _x select 2 }, "DESCEND"] call BIS_fnc_sortBy;
private _high = _sorted select 0;
private _posHigh = [(_high select 0) * _step, (_high select 1) * _step];
private _second = _sorted select (_sorted findIf { [(_x select 0) * _step, (_x select 1) * _step] distance2D _posHigh > 3000 });
private _posSecond = [(_second select 0) * _step, (_second select 1) * _step];

// deepest valley: lowest compared with the mean of its surroundings (600 m around)
private _valley = [1e9, [0, 0]];
{
    _x params ["_i", "_j", "_z"];
    private _sum = 0;
    private _count = 0;
    for "_a" from -6 to 6 step 2 do {
        for "_b" from -6 to 6 step 2 do {
            private _zz = (_h select ((_i + _a) max 0 min _n)) select ((_j + _b) max 0 min _n);
            _sum = _sum + _zz;
            _count = _count + 1;
        };
    };
    private _depth = _z - _sum / _count;
    private _pos = [_i * _step, _j * _step];
    if (_depth < (_valley select 0) && { _pos distance2D _posHigh > 1500 && { _pos distance2D _posSecond > 1500 } }) then {
        _valley = [_depth, _pos];
    };
} forEach _land;

[
    ["acrex_relay_large",  _posHigh,         "highest point"],
    ["acrex_relay_medium", _posSecond,       "second peak"],
    ["acrex_relay_medium", _valley select 1, "valley"]
]
