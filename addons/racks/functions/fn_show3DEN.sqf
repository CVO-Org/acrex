#include "..\script_component.hpp"

/*
* Author: Zorn
* Shows the radios from the 3DEN attributes of a housing in the editor. In the mission the server does it.
*
* Arguments:
* 0: Housing <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_station] call acrex_racks_fnc_show3DEN
*
* Public: No
*/

params ["_object"];

if !(is3DEN) exitWith {};

private _radios = [];
for "_slot" from 1 to getNumber (configOf _object >> QGVAR(slots)) do { _radios pushBack (_object getVariable [format [QGVAR(start_radio%1), _slot], ""]) };
[_object, _radios] call FUNC(showRadios);
