#include "..\script_component.hpp"

/*
* Author: Zorn
* Creates the low object at the foot of a relay that carries its radio racks. ACRE2 measures the rack access
* (10 m) to the model centre, which on a tall tower is out of reach from the ground (#5).
* The object is attached to the relay (moves with it), can't be damaged and is deleted when the relay is deleted
* or destroyed - nobody keeps using the radios of a dead relay.
* Server only.
*
* Config entries of the relay class:
*   acrex_relay_rackObject     - class of the object, empty = racks on the relay itself <STRING>
*   acrex_relay_rackOffset[]   - {x, y} from the relay's position in its model directions, in metres <ARRAY>
*
* Arguments:
* 0: Relay object <OBJECT>
*
* Return Value:
* Object for the racks (the relay itself without acrex_relay_rackObject) <OBJECT>
*
* Example:
* [_tower] call acrex_relay_fnc_createRackObject
*
* Public: No
*/

params ["_relay"];

private _config = configOf _relay;
private _class = getText (_config >> QGVAR(rackObject));
if (_class isEqualTo "" || { !isClass (configFile >> "CfgVehicles" >> _class) }) exitWith {
    if (_class isNotEqualTo "") then { WARNING_1("relay rack object class %1 not found - racks go on the relay",_class); };
    _relay
};

(getArray (_config >> QGVAR(rackOffset)) + [0, 0]) params ["_offsetX", "_offsetY"];

// model x/y of the relay in world directions (getDir: clockwise from north)
private _dir = getDir _relay;
private _pos = (getPosASL _relay) vectorAdd [
    _offsetX * cos _dir + _offsetY * sin _dir,
    -_offsetX * sin _dir + _offsetY * cos _dir,
    0
];
_pos set [2, getTerrainHeightASL _pos];

private _rackObject = createVehicle [_class, ASLToATL _pos, [], 0, "CAN_COLLIDE"];
_rackObject setDir _dir;
_rackObject setPosASL _pos;
_rackObject allowDamage false;
_rackObject attachTo [_relay];

_relay setVariable [QGVAR(rackObject), _rackObject, true];
{
    _relay addEventHandler [_x, {
        params ["_relay"];
        deleteVehicle (_relay getVariable [QGVAR(rackObject), objNull]);
    }];
} forEach ["Deleted", "Killed"];

_rackObject
