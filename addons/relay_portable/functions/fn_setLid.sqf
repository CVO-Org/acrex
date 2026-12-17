#include "..\script_component.hpp"

/*
* Author: Zorn
* Action of a relay case: opens or closes its lid. Only with the lid open the radio in the case can be reached.
*
* Arguments:
* 0: Relay case <OBJECT>
* 1: Open <BOOL>
*
* Return Value:
* None
*
* Example:
* [_case, true] call acrex_relay_portable_fnc_setLid
*
* Public: Yes
*/

params [["_case", objNull, [objNull]], ["_open", true, [true]]];

if (isNull _case) exitWith {};

[ QGVAR(setLid), [_case, _open] ] call CBA_fnc_serverEvent;
