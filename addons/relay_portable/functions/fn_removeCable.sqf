#include "..\script_component.hpp"

/*
* Author: Zorn
* Removes the cable of a relay case (acrex_relay_portable_fnc_createCable), on the server.
*
* Arguments:
* 0: Relay case <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_case] call acrex_relay_portable_fnc_removeCable
*
* Public: No
*/

params [["_case", objNull, [objNull]]];

if (!isServer || { isNull _case }) exitWith {};

(_case getVariable [QGVAR(cable), []]) params [["_rope", objNull], ["_atGsa", objNull], ["_atCase", objNull]];
if (!isNull _rope) then { ropeDestroy _rope; };
{ deleteVehicle _x } forEach [_atGsa, _atCase];

_case setVariable [QGVAR(cable), []];
