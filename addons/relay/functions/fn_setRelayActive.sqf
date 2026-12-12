#include "..\script_component.hpp"

/*
* Author: Zorn
* Switches a relay on or off. Runs on the server; called elsewhere, it is sent to the server.
*
* Arguments:
* 0: Object of the relay <OBJECT>
* 1: On <BOOL>
*
* Return Value:
* Accepted <BOOL>
*
* Example:
* [_mast, false] call acrex_relay_fnc_setRelayActive
*
* Public: Yes
*/

params [ ["_object", objNull, [objNull]], ["_active", true, [true]] ];

if (isNull _object) exitWith { false };

if !(isServer) exitWith {
    [ QGVAR(setRelayActive), [_object, _active] ] call CBA_fnc_serverEvent;
    true
};

private _relays = (missionNamespace getVariable [QGVAR(relays), []]) select { !isNull (_x get "object") };
private _index = _relays findIf { (_x get "object") isEqualTo _object };
if (_index == -1) exitWith { false };

(_relays select _index) set ["active", _active];
missionNamespace setVariable [ QGVAR(relays), _relays, true ];

true
