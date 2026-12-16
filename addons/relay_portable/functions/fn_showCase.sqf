#include "..\script_component.hpp"

/*
* Author: Zorn
* Shows the lid of a relay case, on this machine.
*
* Arguments:
* 0: Relay case <OBJECT>
* 1: Lid open <BOOL>
*
* Return Value:
* None
*
* Example:
* [_case, true] call acrex_relay_portable_fnc_showCase
*
* Public: No
*/

params [["_case", objNull, [objNull]], ["_open", false, [false]]];

if (isNull _case) exitWith {};
_case animateSource ["lid", parseNumber _open];
