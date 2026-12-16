#include "..\script_component.hpp"

/*
* Author: Zorn
* A Radio Station Rack is destroyed or deleted: its ACRE2 racks go at once, and the mounted radios with them. A radio that was
* just being mounted and belongs to the server already is laid down, one that is still with the player stays there. Server only.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_box] call acrex_racks_fnc_clearRack
*
* Public: No
*/

params ["_object"];

if (!isServer) exitWith {};

// gives the ground spike free while ACRE2 still knows the radio (sys_gsa leaves it marked otherwise)
[_object] call FUNC(disconnectServer);

{
    if ((_x get "object") isNotEqualTo _object) then { continue };
    _x set ["done", true];
    if (_x getOrDefault ["released", false]) then { [_x get "radio", [_object] call FUNC(getGroundPos)] call FUNC(layDown) };
} forEach GVAR(jobs);

{ [_object, _x] call FUNC(removeRack) } forEach +([_object] call acre_sys_rack_fnc_getVehicleRacks);

{ [_object, _forEachIndex, "", "", STATE_EMPTY] call FUNC(setSlot) } forEach (_object getVariable [QGVAR(slots), []]);

[format [QGVAR(racks_%1), netId _object]] call CBA_fnc_removeGlobalEventJIP;
GVAR(racks) = GVAR(racks) - [_object];
