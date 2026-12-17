#include "..\script_component.hpp"

/*
* Author: Zorn
* Notes an external antenna as that of a Radio Station Rack and lays the cable, on the server. Without any check and without the radios:
* acrex_racks_fnc_connectServer, acrex_racks_fnc_updateAntennas.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Antenna <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_box, _groundSpike] call acrex_racks_fnc_linkAntenna
*
* Public: No
*/

params ["_object", "_antenna"];

_object setVariable [QGVAR(externalAntenna), _antenna, true];
private _racks = (_antenna getVariable [QGVAR(connectedRacks), []]) select { !isNull _x };
// the first free socket, for antennas that have several (acrex_racks_fnc_getConnectorPos)
private _used = (_racks - [_object]) apply { _x getVariable [QGVAR(socket), 0] };
private _socket = 0;
while { _socket in _used } do { _socket = _socket + 1 };
_object setVariable [QGVAR(socket), _socket];
_racks pushBackUnique _object;
_antenna setVariable [QGVAR(connectedRacks), _racks, true];

// for a mast that is put on or taken off (acrex_racks_fnc_checkConnections), only known to the server: [class, position, direction,
// when ACRE2 disconnected it or it was gone (-1: neither), antennas of the other kind around it while it was still there]
_object setVariable [QGVAR(antennaPlace), [typeOf _antenna, getPosASL _antenna, vectorDir _antenna, -1, [_antenna] call FUNC(getMastPairs)]];
[_object, _antenna] call FUNC(createCable);
