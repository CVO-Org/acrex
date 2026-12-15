#include "..\script_component.hpp"

/*
* Author: Zorn
* Lays ACRE2's antenna cable between a relay case and its ground spike (server, global objects).
* Like ACRE2's cable from a ground spike to a player (sys_core fnc_handleConnectorRope): a rope between two hidden
* helper objects, one at the ground spike and one attached to the case.
* Also remembers where the ground spike stands, for a mast change (acrex_relay_portable_fnc_handleConnect).
*
* Arguments:
* 0: Relay case <OBJECT>
* 1: Ground spike <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_case, _gsa] call acrex_relay_portable_fnc_createCable
*
* Public: No
*/

params [["_case", objNull, [objNull]], ["_gsa", objNull, [objNull]]];

if (!isServer || { isNull _case } || { isNull _gsa }) exitWith {};

[_case] call FUNC(removeCable);

private _atGsa = createVehicle [CABLE_HELPER, getPosATL _gsa, [], 0, "CAN_COLLIDE"];
_atGsa allowDamage false;
_atGsa disableCollisionWith _gsa;
_atGsa setPosATL (getPosATL _gsa);
hideObjectGlobal _atGsa;

private _atCase = createVehicle [CABLE_HELPER, getPosATL _case, [], 0, "CAN_COLLIDE"];
_atCase allowDamage false;
_atCase attachTo [_case, [0, 0, 0.2]];
hideObjectGlobal _atCase;

// a little slack so the cable lies on the ground
private _rope = ropeCreate [_atGsa, [0, 0, 0], (_gsa distance _case) + 1.5, nil, nil, CABLE_ROPE];
_atCase ropeAttachTo _rope;

_case setVariable [QGVAR(cable), [_rope, _atGsa, _atCase, _gsa]];
// last entry: when ACRE2 disconnected it (CBA_missionTime), -1 while connected
_case setVariable [QGVAR(groundSpike), [_gsa, typeOf _gsa, getPosASL _gsa, vectorDir _gsa, -1]];
