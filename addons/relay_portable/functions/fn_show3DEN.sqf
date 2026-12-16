#include "..\script_component.hpp"

/*
* Author: Zorn
* Shows the 3DEN attributes of a relay case (radio at start, lid open) in the editor. In the mission the server does it.
*
* Arguments:
* 0: Relay case <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_case] call acrex_relay_portable_fnc_show3DEN
*
* Public: No
*/

params ["_case"];

if !(is3DEN) exitWith {};

[_case, [_case getVariable [QGVAR(radio), ""]]] call EFUNC(racks,showRadios);
[_case, _case getVariable [QGVAR(lidOpen), false]] call FUNC(showCase);
