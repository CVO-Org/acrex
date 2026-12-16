#include "..\script_component.hpp"

/*
* Author: Zorn
* Lays a radio on the ground.
*
* Arguments:
* 0: Radio ID <STRING>
* 1: Position ASL <ARRAY>
*
* Return Value:
* What it lies in <OBJECT>
*
* Example:
* ["acre_prc152_id_1", getPosASL player] call acrex_racks_fnc_layDown
*
* Public: No
*/

params ["_radio", "_pos"];

private _holder = createVehicle ["GroundWeaponHolder", ASLToATL _pos, [], 0, "CAN_COLLIDE"];
_holder addItemCargoGlobal [_radio, 1];

_holder
