#include "..\script_component.hpp"

/*
* Author: Zorn
* Lays ACRE2's antenna cable between a relay case and its ground spike (server, global objects).
* Like ACRE2's cable from a ground spike to a player (sys_core fnc_handleConnectorRope): a rope between two hidden
* helper objects, one placed at the case's antenna socket and one attached to the ground spike. ACRE2's cable ends at the ground, also with
* a mast; this one ends at the connector of the ground spike, on top of the mast (acrex_relay_portable_fnc_getConnectorPos).
* The rope has to start at the case, from a helper that is not attached: with an attached helper at its start the game
* does not move the rope, it stays a straight line that ends short of the ground spike. But a helper that is not attached
* falls, through the ground, as soon as something wakes it up. So it is attached once the cable has come to rest
* (CABLE_SETTLE_TIME). The server lays the cable again when the case has been moved (acrex_relay_portable_fnc_checkCases)
* and when a player has joined (acrex_relay_portable_fnc_renewCables).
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

private _connector = [_gsa] call FUNC(getConnectorPos);
private _atGsa = createVehicle [CABLE_HELPER, getPosATL _gsa, [], 0, "CAN_COLLIDE"];
_atGsa allowDamage false;
_atGsa disableCollisionWith _gsa;
_atGsa attachTo [_gsa, _connector];
hideObjectGlobal _atGsa;

private _socket = _case selectionPosition [CABLE_CASE_POINT, "Memory"];
private _casePos = _case modelToWorldWorld _socket;
private _atCase = createVehicle [CABLE_HELPER, ASLToATL _casePos, [], 0, "CAN_COLLIDE"];
_atCase allowDamage false;
_atCase disableCollisionWith _case;
_atCase setPosASL _casePos;
hideObjectGlobal _atCase;

// between the two ends: with a mast the cable is longer than the way from the ground spike's foot to the case
private _length = (_gsa modelToWorldWorld _connector) vectorDistance _casePos;
private _rope = ropeCreate [_atCase, [0, 0, 0], _atGsa, [0, 0, 0], _length + ((_length * CABLE_SLACK) min CABLE_SLACK_MAX), nil, nil, CABLE_ROPE];

[{
    params ["_atCase", "_case", "_socket"];
    // the cable was removed or laid again in the meantime
    if (isNull _atCase || { isNull _case }) exitWith {};
    _atCase attachTo [_case, _socket vectorAdd [0, 0, CABLE_HELPER_HEIGHT]];
}, [_atCase, _case, _socket], CABLE_SETTLE_TIME] call CBA_fnc_waitAndExecute;

_case setVariable [QGVAR(cable), [_rope, _atGsa, _atCase, _gsa]];
// to see when the case has been moved (acrex_relay_portable_fnc_checkCases)
_case setVariable [QGVAR(cableCasePos), getPosASL _case];
// last entry: when ACRE2 disconnected it (CBA_missionTime), -1 while connected
_case setVariable [QGVAR(groundSpike), [_gsa, typeOf _gsa, getPosASL _gsa, vectorDir _gsa, -1]];
