#include "..\script_component.hpp"

/*
* Author: Zorn
* Opens or closes the lid of a relay case. Server only.
*
* Arguments:
* 0: Relay case <OBJECT>
* 1: Open <BOOL>
*
* Return Value:
* None
*
* Example:
* [_case, true] call acrex_relay_portable_fnc_setLidServer
*
* Public: No
*/

params [["_case", objNull, [objNull]], ["_open", true, [true]]];

if (!isServer || { !alive _case } || { getNumber (configOf _case >> QGVAR(isCase)) != 1 }) exitWith {};

_case setVariable [QGVAR(lidOpen), _open, true];
[_case, _open] call EFUNC(racks,setOpen);
[_case] call FUNC(updateCase);
