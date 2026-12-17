#include "..\script_component.hpp"

/*
* Author: Zorn
* Action: mounts a radio of the unit in a slot. The server decides (acrex_racks_fnc_mountRadioServer); until then
* the radio stays with the unit.
*
* Arguments:
* 0: Unit <OBJECT>
* 1: Object <OBJECT>
* 2: Slot, from 0 <NUMBER>
* 3: Radio ID <STRING>
*
* Return Value:
* None
*
* Example:
* [player, _box, 0, "acre_prc152_id_1"] call acrex_racks_fnc_mountRadio
*
* Public: No
*/

params ["_unit", "_object", "_slot", "_radio"];

[QGVAR(mountRadio), [_unit, _object, _slot, _radio]] call CBA_fnc_serverEvent;
