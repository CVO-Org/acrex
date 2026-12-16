#include "..\script_component.hpp"

/*
* Author: Zorn
* Lays ACRE2's antenna cable between a Radio Station Rack and its ground spike (server, global objects).
* Like ACRE2's cable from a ground spike to a player (sys_core fnc_handleConnectorRope): a rope between two hidden
* helper objects, one placed at the housing's antenna socket and one attached to the ground spike. ACRE2's cable ends at the ground, also with
* a mast; this one ends at the connector of the ground spike, on top of the mast (acrex_racks_fnc_getConnectorPos).
* The rope has to start at the housing, from a helper that is not attached: with an attached helper at its start the game
* does not move the rope, it stays a straight line that ends short of the ground spike. But a helper that is not attached
* falls, through the ground, as soon as something wakes it up. So it is attached once the cable has come to rest
* (CABLE_SETTLE_TIME). The server lays the cable again when the housing has been moved (acrex_racks_fnc_checkConnections)
* and when a player has joined (acrex_racks_fnc_renewCables).
* Also remembers where the ground spike stands, for a mast change (acrex_racks_fnc_handleConnect).
*
* Arguments:
* 0: Object <OBJECT>
* 1: Ground spike <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_object, _gsa] call acrex_racks_fnc_createCable
*
* Public: No
*/

params [["_object", objNull, [objNull]], ["_gsa", objNull, [objNull]]];

if (!isServer || { isNull _object } || { isNull _gsa }) exitWith {};

[_object] call FUNC(removeCable);

private _connector = [_gsa] call FUNC(getConnectorPos);
private _atGsa = createVehicle [CABLE_HELPER, getPosATL _gsa, [], 0, "CAN_COLLIDE"];
_atGsa allowDamage false;
_atGsa disableCollisionWith _gsa;
_atGsa attachTo [_gsa, _connector];
hideObjectGlobal _atGsa;

private _point = getText (configOf _object >> QGVAR(cablePoint));
private _socket = _object selectionPosition [[_point, CABLE_POINT] select (_point isEqualTo ""), "Memory"];
private _objectPos = _object modelToWorldWorld _socket;
private _atObject = createVehicle [CABLE_HELPER, ASLToATL _objectPos, [], 0, "CAN_COLLIDE"];
_atObject allowDamage false;
_atObject disableCollisionWith _object;
_atObject setPosASL _objectPos;
hideObjectGlobal _atObject;

// between the two ends: with a mast the cable is longer than the way from the ground spike's foot to the housing
private _length = (_gsa modelToWorldWorld _connector) vectorDistance _objectPos;
private _rope = ropeCreate [_atObject, [0, 0, 0], _atGsa, [0, 0, 0], _length + ((_length * CABLE_SLACK) min CABLE_SLACK_MAX), nil, nil, CABLE_ROPE];

[{
    params ["_atObject", "_object", "_socket"];
    // the cable was removed or laid again in the meantime
    if (isNull _atObject || { isNull _object }) exitWith {};
    _atObject attachTo [_object, _socket vectorAdd [0, 0, CABLE_HELPER_HEIGHT]];
}, [_atObject, _object, _socket], CABLE_SETTLE_TIME] call CBA_fnc_waitAndExecute;

_object setVariable [QGVAR(cable), [_rope, _atGsa, _atObject, _gsa]];
// to see when the housing has been moved (acrex_racks_fnc_checkConnections)
_object setVariable [QGVAR(cableObjectPos), getPosASL _object];
// last entry: when ACRE2 disconnected it (CBA_missionTime), -1 while connected
_object setVariable [QGVAR(groundSpike), [_gsa, typeOf _gsa, getPosASL _gsa, vectorDir _gsa, -1]];
