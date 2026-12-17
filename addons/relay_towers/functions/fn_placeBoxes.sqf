#include "..\script_component.hpp"

/*
* Author: Zorn
* Gives the known towers their connector boxes, at mission start: those placed in the mission at once, those of the terrain while the map
* is searched, one square per frame. Server only.
*
* Arguments:
* 0: BOXES_ALL (0), BOXES_PLACED (1) or BOXES_NONE (2) <NUMBER>
*
* Return Value:
* None
*
* Example:
* [0] call acrex_relay_towers_fnc_placeBoxes
*
* Public: No
*/

params ["_which"];

if (!isServer || { _which == BOXES_NONE }) exitWith {};

private _start = diag_tickTime;
private _placed = [] call FUNC(findTowers);
{ [_x] call FUNC(addBox) } forEach _placed;
INFO_2("%1 placed towers, done in %2 ms",count _placed,(1000 * (diag_tickTime - _start)) toFixed 1);
if (_which == BOXES_PLACED) exitWith {};

private _squares = [];
for "_x1" from SEARCH_SQUARE / 2 to worldSize + SEARCH_SQUARE / 2 step SEARCH_SQUARE do {
    for "_y1" from SEARCH_SQUARE / 2 to worldSize + SEARCH_SQUARE / 2 step SEARCH_SQUARE do { _squares pushBack [_x1, _y1] };
};
// [squares left, how many, start, ms of all steps, of the longest one, towers found]
GVAR(search) = [_squares, count _squares, diag_tickTime, 0, 0, 0];

[{
    GVAR(search) params ["_squares", "_count", "_begin", "_sum", "_longest", "_found"];
    if (_squares isEqualTo []) exitWith {
        [_this select 1] call CBA_fnc_removePerFrameHandler;
        GVAR(search) = [];
        INFO_5("%1 towers of the map found in %2 squares, %3 s; %4 ms of work, the longest step %5 ms",_found,_count,(diag_tickTime - _begin) toFixed 1,_sum toFixed 0,_longest toFixed 1);
    };

    private _start = diag_tickTime;
    // the corners too; a tower can be in the circles of several squares
    private _known = GVAR(boxes) apply { _x select 0 };
    private _towers = ([_squares deleteAt 0, SEARCH_SQUARE / 2 * sqrt 2] call FUNC(findTowers)) - _known;
    { [_x] call FUNC(addBox) } forEach _towers;
    private _ms = 1000 * (diag_tickTime - _start);
    GVAR(search) set [3, _sum + _ms];
    GVAR(search) set [4, _longest max _ms];
    GVAR(search) set [5, _found + count _towers];
}, 0] call CBA_fnc_addPerFrameHandler;
