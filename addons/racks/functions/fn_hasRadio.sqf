#include "..\script_component.hpp"

/*
* Author: Zorn
* Whether a unit carries a radio.
*
* Arguments:
* 0: Unit <OBJECT>
* 1: Radio ID <STRING>
*
* Return Value:
* Carries it <BOOL>
*
* Example:
* [player, "acre_prc152_id_1"] call acrex_racks_fnc_hasRadio
*
* Public: No
*/

params ["_unit", "_radio"];

(items _unit + assignedItems _unit) findIf { _x == _radio } != -1
