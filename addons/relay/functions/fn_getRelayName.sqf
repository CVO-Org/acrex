#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the name of a relay as players see it: its "name" setting (acrex_relay_fnc_addRelay, or the attribute in 3DEN),
* otherwise the name of its object and the map grid, e.g. "Radio Relay (Medium) 042123".
*
* Arguments:
* 0: Relay <HASHMAP>
*
* Return Value:
* Name <STRING>
*
* Example:
* [_relay] call acrex_relay_fnc_getRelayName
*
* Public: No
*/

params ["_relay"];

// the hint of "Check relay" is structured text
private _name = ((_relay getOrDefault ["name", ""]) splitString "<>&") joinString "";
if (_name isNotEqualTo "") exitWith { _name };

private _object = _relay get "object";
format ["%1 %2", getText (configOf _object >> "displayName"), mapGridPosition _object]
