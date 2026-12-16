#include "..\script_component.hpp"

/*
* Author: Zorn
* Every machine, also one that joins later, sends changes of the object's ACRE2 racks at once. ACRE2 holds them back for up to
* 5 s otherwise, and the server takes a radio for doubled or lost. Server only.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_box] call acrex_racks_fnc_announceRacks
*
* Public: No
*/

params ["_object"];

[QGVAR(racksChanged), [+([_object] call acre_sys_rack_fnc_getVehicleRacks)], format [QGVAR(racks_%1), netId _object]] call CBA_fnc_globalEventJIP;
