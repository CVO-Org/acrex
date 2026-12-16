#include "..\script_component.hpp"

/*
* Author: Zorn
* Finds the nearest standing tower the module can use: part of the terrain or placed, listed in acrex_relay_towers_towers
* with a measured place for the cabinet, without a cabinet of this addon and no relay object itself. Server only.
*
* Arguments:
* 0: Position AGL <ARRAY>
* 1: Radius in metres <NUMBER>
*
* Return Value:
* Tower, objNull if there is none <OBJECT>
*
* Example:
* [getPos player, 50] call acrex_relay_towers_fnc_findTower
*
* Public: No
*/

params ["_position", "_radius"];

// nearestObjects misses terrain objects without a config class, nearestTerrainObjects misses placed ones
private _objects = nearestTerrainObjects [_position, [], _radius, false, true];
{ _objects pushBackUnique _x } forEach (nearestObjects [_position, ["Static"], _radius, true]);

private _used = GVAR(placed) apply { _x select 0 };

private _towers = _objects select {
    private _tower = _x;
    private _config = [_tower] call FUNC(getTowerConfig);
    !isNull _config
    && { getArray (_config >> "cabinetPosition") isNotEqualTo [] }
    && { alive _tower }
    && { !isObjectHidden _tower }
    && { !(_tower in _used) }
    && { getNumber (configOf _tower >> QEGVAR(relay,isRelay)) == 0 }
};
if (_towers isEqualTo []) exitWith { objNull };

_towers = _towers apply { [_x distance2D _position, _x] };
private _nearest = _towers select 0;
{ if (_x select 0 < _nearest select 0) then { _nearest = _x } } forEach _towers;

_nearest select 1
