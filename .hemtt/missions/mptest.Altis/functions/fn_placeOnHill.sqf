/*
* Author: Zorn
* Moves a placed relay to the highest free spot on dry, flat enough ground near its 3DEN position.
* Called from the relay's init field on the server, before the relay addon creates its rack terminal
* (that waits a frame), so the terminal is built at the new spot. Deterministic: the same spot every start.
* The relay addon is not touched - this only moves the object.
*
* Arguments:
* 0: Relay object <OBJECT>
* 1: Search radius in metres <NUMBER> (default: 1500)
*
* Return Value:
* New position ATL <ARRAY>
*
* Example:
* if (isServer) then { [this, 1500] call mptest_fnc_placeOnHill };
*
* Public: No
*/

#define GRID 50

params [ ["_object", objNull, [objNull]], ["_radius", 1500, [0]] ];

if ( !isServer || { isNull _object } ) exitWith { getPosATL _object };

private _center = getPosATL _object;
private _spots = [];
for "_dx" from -_radius to _radius step GRID do {
    for "_dy" from -_radius to _radius step GRID do {
        if ( _dx * _dx + _dy * _dy > _radius * _radius ) then { continue };
        private _pos = [(_center select 0) + _dx, (_center select 1) + _dy, 0];
        if ( surfaceIsWater _pos ) then { continue };
        if ( ((surfaceNormal _pos) select 2) < 0.95 ) then { continue };
        _spots pushBack [getTerrainHeightASL _pos, _pos];
    };
};
_spots sort false;

// the highest spot without buildings, rocks or other towers around
private _types = ["BUILDING", "HOUSE", "CHURCH", "CHAPEL", "BUNKER", "FORTRESS", "LIGHTHOUSE", "TRANSMITTER", "WATERTOWER", "VIEW-TOWER", "ROCK", "ROCKS", "RUIN", "POWER LINES", "POWERWIND", "POWERSOLAR", "FUELSTATION", "TOURISM", "STACK", "MAIN ROAD", "ROAD", "TRACK"];
private _index = _spots findIf { (nearestTerrainObjects [_x select 1, _types, 15, false, true]) isEqualTo [] };

if ( _index == -1 ) exitWith {
    _object setPosATL [_center select 0, _center select 1, 0];
    _object setVectorUp [0, 0, 1];
    ["R03", "FAIL", format ["relay on hill | no free spot within %1 m of %2 - left at the 3DEN position", _radius, _center]] call mptest_fnc_log;
    getPosATL _object
};

(_spots select _index) params ["_height", "_pos"];
_object setPosATL _pos;
_object setVectorUp [0, 0, 1];

["R03", "INFO", format ["relay on hill | %1 (%2) moved %3 m to %4, terrain %5 m ASL",
    vehicleVarName _object, typeOf _object, round (_center distance2D _pos), _pos apply { round _x }, round _height]] call mptest_fnc_log;

_pos
