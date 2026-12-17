#include "..\script_component.hpp"

/*
* Author: Zorn
* The name of a relay in the checks at a Radio Station Rack. They also list relays of the other side, so a relay without a name is called
* by its kind and number, never by its place.
*
* Arguments:
* 0: Relay <HASHMAP>
*
* Return Value:
* Name <STRING>
*
* Example:
* [_relay] call acrex_relay_fnc_getCheckName
*
* Public: No
*/

params ["_relay"];

// the hint is structured text
private _name = ((_relay getOrDefault ["name", ""]) splitString "<>&") joinString "";
if (_name isNotEqualTo "") exitWith { _name };

format ["%1 %2", getText (configOf (_relay get "object") >> "displayName"), _relay get "id"]
