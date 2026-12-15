#include "..\script_component.hpp"

/*
* Author: Zorn
* Switches a relay on or off, for mission scripts. Players switch the relay's radio instead: no radio, no relay.
* Runs on the server; called elsewhere, it is sent to the server.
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

private _relays = missionNamespace getVariable [QGVAR(relays), []];
private _index = _relays findIf { (_x get "object") isEqualTo _object };
if (_index == -1) exitWith { false };

private _relay = _relays select _index;
if ((_relay get "active") isEqualTo _active) exitWith { true };

_relay set ["active", _active];
missionNamespace setVariable [ QGVAR(relays), _relays, true ];
[ QGVAR(activeChanged), [_object, _active, _relay get "id"] ] call CBA_fnc_globalEvent;

true
