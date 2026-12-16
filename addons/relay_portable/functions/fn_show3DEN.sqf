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

private _class = _case getVariable [QGVAR(radio), ""];
private _radio = ((CASE_RACKS select { (_x select 1) == _class }) param [0, ["", "", ""]]) select 2;
[_case, _radio, _case getVariable [QGVAR(lidOpen), false]] call FUNC(showCase);
