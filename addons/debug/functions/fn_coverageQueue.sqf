#include "..\script_component.hpp"

/*
* Author: Zorn
* Per frame handler of the coverage map: works off the marker queue a slice per frame, so thousands of squares
* are deleted or recoloured without freezing the game. Ops: [0, marker] delete, [1, marker, colour, alpha] recolour.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [FUNC(coverageQueue), 0] call CBA_fnc_addPerFrameHandler
*
* Public: No
*/

private _queue = GVAR(queue);
private _count = count _queue;
if (_count == 0) exitWith {};

private _end = (GVAR(queueIndex) + QUEUE_PER_FRAME) min _count;
for "_n" from GVAR(queueIndex) to _end - 1 do {
    private _op = _queue select _n;
    if ((_op select 0) == 0) then {
        deleteMarkerLocal (_op select 1);
    } else {
        _op params ["", "_marker", "_color", "_alpha"];
        _marker setMarkerColorLocal _color;
        _marker setMarkerAlphaLocal _alpha;
    };
};
GVAR(queueIndex) = _end;
if (_end >= _count) then {
    GVAR(queue) = [];
    GVAR(queueIndex) = 0;
};
