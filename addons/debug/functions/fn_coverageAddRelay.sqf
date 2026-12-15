#include "..\script_component.hpp"

/*
* Author: Zorn
* Places a relay tower of the relay addon on the ground. The relay sets itself up (CBA init, rack radios).
*
* Arguments:
* 0: Position [x, y] <ARRAY>
* 1: Class: acrex_relay_medium or acrex_relay_large <STRING>
*
* Return Value:
* Tower <OBJECT>
*
* Example:
* [[3400, 2900], "acrex_relay_large"] call acrex_debug_fnc_coverageAddRelay
*
* Public: Yes
*/

params ["_pos", ["_class", "acrex_relay_medium"]];
createVehicle [_class, [_pos select 0, _pos select 1, 0], [], 0, "CAN_COLLIDE"]
