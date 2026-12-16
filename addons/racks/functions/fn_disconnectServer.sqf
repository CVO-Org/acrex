#include "..\script_component.hpp"

/*
* Author: Zorn
* Disconnects a Radio Station Rack from its external antenna, on the server: cable away, every radio has its own antenna again, and the
* antenna is free for others. Also when it is destroyed or gone. Does nothing without one.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_box] call acrex_racks_fnc_disconnectServer
*
* Public: No
*/

params [["_object", objNull, [objNull]]];

if (!isServer || { isNull _object } || { (_object getVariable [QGVAR(antennaPlace), []]) isEqualTo [] }) exitWith {};

private _antenna = _object getVariable [QGVAR(externalAntenna), objNull];
_object setVariable [QGVAR(antennaPlace), nil];
_object setVariable [QGVAR(externalAntenna), objNull, true];
[_object] call FUNC(updateAntennas);
[_object] call FUNC(removeCable);

if (isNull _antenna) exitWith {};
_antenna setVariable [QGVAR(connectedRacks), (_antenna getVariable [QGVAR(connectedRacks), []]) select { !isNull _x && { _x isNotEqualTo _object } }, true];
[_antenna] call FUNC(updateMark);
