#include "..\script_component.hpp"

/*
* Author: Zorn
* Action: takes a radio out of a Radio Station Rack. The server decides who gets it (acrex_racks_fnc_takeRadioServer).
*
* Arguments:
* 0: Unit that gets the radio <OBJECT>
* 1: Object <OBJECT>
* 2: Slot, from 0 <NUMBER>
* 3: Radio ID <STRING>
*
* Return Value:
* None
*
* Example:
* [player, _box, 0, "acre_prc152_id_1"] call acrex_racks_fnc_takeRadio
*
* Public: No
*/

params [["_unit", objNull], ["_object", objNull], ["_slot", 0], ["_radio", ""]];

if (isNull _unit || { isNull _object } || { _radio isEqualTo "" }) exitWith { WARNING_4("take out: unit %1, object %2, slot %3, radio '%4'",_unit,_object,_slot,_radio) };

// as ACRE2: without room the radio stays in the rack
if !(_unit canAdd _radio) exitWith { [localize "STR_ACRE_sys_rack_unableUnmount"] call CBA_fnc_notify };

[QGVAR(takeRadio), [_unit, _object, _slot, _radio]] call CBA_fnc_serverEvent;
