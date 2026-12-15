#include "..\script_component.hpp"

/*
* Author: Zorn
* Puts the rack object of a relay on the ground at the relay's foot (acrex_relay_rackOffset[] of the relay class) and
* attaches it to the relay. Server only.
*
* Arguments:
* 0: Relay object <OBJECT>
* 1: Rack object <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_tower, _terminal] call acrex_relay_fnc_placeRackObject
*
* Public: No
*/

params ["_relay", "_rackObject"];

(getArray (configOf _relay >> QGVAR(rackOffset)) + [0, 0]) params ["_offsetX", "_offsetY"];

// model x/y of the relay in world directions (getDir: clockwise from north)
private _dir = getDir _relay;
private _pos = (getPosASL _relay) vectorAdd [
    _offsetX * cos _dir + _offsetY * sin _dir,
    -_offsetX * sin _dir + _offsetY * cos _dir,
    0
];
_pos set [2, getTerrainHeightASL _pos];

detach _rackObject;
_rackObject setDir _dir;
_rackObject setPosASL _pos;
_rackObject attachTo [_relay];
_rackObject setVariable [QGVAR(placedFor), [getPosASL _relay, _dir]];
