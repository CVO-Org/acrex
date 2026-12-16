#include "..\script_component.hpp"

/*
* Author: Zorn
* Removes the cable of a Radio Station Rack (acrex_racks_fnc_createCable), on the server.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_object] call acrex_racks_fnc_removeCable
*
* Public: No
*/

params [["_object", objNull, [objNull]]];

if (!isServer || { isNull _object }) exitWith {};

(_object getVariable [QGVAR(cable), []]) params [["_rope", objNull], ["_atGsa", objNull], ["_atObject", objNull]];
if (!isNull _rope) then { ropeDestroy _rope; };
{ deleteVehicle _x } forEach [_atGsa, _atObject];

_object setVariable [QGVAR(cable), []];
