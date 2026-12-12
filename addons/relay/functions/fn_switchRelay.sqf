#include "..\script_component.hpp"

/*
* Author: Zorn
* Switches a relay on or off from an ACE action and tells the player.
*
* Arguments:
* 0: Object of the relay <OBJECT>
* 1: On <BOOL>
*
* Return Value:
* None
*
* Example:
* [cursorObject, false] call acrex_relay_fnc_switchRelay
*
* Public: No
*/

params ["_object", "_active"];

[_object, _active] call FUNC(setRelayActive);

[ localize ([LSTRING(switchedOff), LSTRING(switchedOn)] select _active) ] call CBA_fnc_notify;
