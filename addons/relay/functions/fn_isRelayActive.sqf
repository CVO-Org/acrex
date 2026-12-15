#include "..\script_component.hpp"

/*
* Author: Zorn
* Checks whether an object is a relay that is switched on and not destroyed.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* Active relay <BOOL>
*
* Example:
* [cursorObject] call acrex_relay_fnc_isRelayActive
*
* Public: Yes
*/

params [ ["_object", objNull, [objNull]] ];

if !(alive _object) exitWith { false };

private _relays = call FUNC(getRelays);
private _index = _relays findIf { (_x get "object") isEqualTo _object };

_index != -1 && { (_relays select _index) get "active" }
