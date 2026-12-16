#include "..\script_component.hpp"

/*
* Author: Zorn
* Action of a relay case: takes the radio out of its rack. The server decides who gets it
* (acrex_relay_portable_fnc_takeRadioServer).
*
* Arguments:
* 0: Unit that gets the radio <OBJECT>
* 1: Relay case <OBJECT>
* 2: Rack ID <STRING>
* 3: Radio ID <STRING>
*
* Return Value:
* None
*
* Example:
* [player, _case, "acre_vrc110_id_1", "acre_prc152_id_1"] call acrex_relay_portable_fnc_takeRadio
*
* Public: No
*/

params [["_unit", objNull, [objNull]], ["_case", objNull, [objNull]], ["_rack", "", [""]], ["_radio", "", [""]]];

if (isNull _unit || { isNull _case }) exitWith {};

// as ACRE2: without room the radio stays in the case
if !(_unit canAdd _radio) exitWith { [localize "STR_ACRE_sys_rack_unableUnmount"] call CBA_fnc_notify };

[ QGVAR(takeRadio), [_unit, _case, _rack, _radio] ] call CBA_fnc_serverEvent;
