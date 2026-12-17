#include "..\script_component.hpp"

/*
* Author: Zorn
* Creates a deployed relay case on the server, so the case stays when the player who set it up leaves.
* It becomes a relay through its init (acrex_relay_portable_fnc_initCase).
*
* Arguments:
* 0: Unit who set it up <OBJECT>
* 1: Deployed case class <STRING>
* 2: Position ASL <ARRAY>
* 3: Direction <NUMBER>
*
* Return Value:
* Relay case <OBJECT>
*
* Example:
* [player, "acrex_relay_portable_deployed_sand", getPosASL player, 0] call acrex_relay_portable_fnc_deployServer
*
* Public: No
*/

params [["_unit", objNull, [objNull]], ["_class", "", [""]], ["_pos", [0, 0, 0], [[]], 3], ["_dir", 0, [0]]];

if (!isServer || { getNumber (configFile >> "CfgVehicles" >> _class >> QGVAR(isCase)) != 1 }) exitWith { objNull };

private _case = createVehicle [_class, ASLToATL _pos, [], 0, "CAN_COLLIDE"];
_case setDir _dir;
_case setPosASL _pos;
_case setVectorUp (surfaceNormal _pos);
// whoever sets it up wants to put a radio in
_case setVariable [QGVAR(lidOpen), true, true];

_case
