#include "..\script_component.hpp"

/*
* Author: Zorn
* Where the connector box of a tower goes: the place of the list, or the first free one beside the tower, outside its own size, in front,
* behind, to the right or to the left.
*
* Arguments:
* 0: Tower <OBJECT>
*
* Return Value:
* [x, y] of the place, direction its front faces: away from the tower <ARRAY>
*
* Example:
* [_tower] call acrex_relay_towers_fnc_getBoxPlace
*
* Public: No
*/

params ["_tower"];

private _config = [_tower] call FUNC(getTowerConfig);
private _listed = getArray (_config >> "boxPosition");
if (_listed isNotEqualTo []) exitWith {
    [(_tower modelToWorldWorld _listed) select [0, 2], getDir _tower + getNumber (_config >> "boxDir")]
};

(boundingBoxReal _tower) params ["_min", "_max"];
private _places = [
    [0, (_max select 1) + BOX_GAP], [0, (_min select 1) - BOX_GAP],
    [(_max select 0) + BOX_GAP, 0], [(_min select 0) - BOX_GAP, 0]
] apply { (_tower modelToWorldWorld [_x select 0, _x select 1, 0]) select [0, 2] };

// a wall, a container or the tower itself: rays through the place at knee height, and from above
private _free = _places findIf {
    private _middle = _x + [getTerrainHeightASL _x + 0.4];
    [[BOX_ROOM, 0, 0], [0, BOX_ROOM, 0], [0, 0, 1.5]] findIf {
        lineIntersectsSurfaces [_middle vectorAdd _x, _middle vectorDiff ([_x, [0, 0, 0.2]] select ((_x select 2) > 0)), objNull, objNull, true, 1, "GEOM", "NONE"] isNotEqualTo []
    } == -1
};
private _place = _places select (_free max 0);
[_place, _tower getDir _place]
