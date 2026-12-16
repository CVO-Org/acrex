#include "..\script_component.hpp"

/*
* Author: Zorn
* Opens or closes a Radio Station Rack, e.g. with the lid of its housing. Closed, nobody can mount, take out or use its radios;
* a player who uses one loses it about a second later (ACRE2 sys_rack fnc_rackPFH). Server only.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Open <BOOL>
*
* Return Value:
* None
*
* Example:
* [_box, false] call acrex_racks_fnc_setOpen
*
* Public: No
*/

params ["_object", "_open"];

if (!isServer) exitWith {};

if ((_object getVariable [QGVAR(open), true]) isNotEqualTo _open) then { _object setVariable [QGVAR(open), _open, true] };
[_object] call FUNC(updateAccess);
