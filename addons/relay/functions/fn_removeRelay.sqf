#include "..\script_component.hpp"

/*
* Author: Zorn
* Removes the relay from an object. Runs on the server; called elsewhere, it is sent to the server.
* Relays whose object was deleted are dropped at the same time.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* Accepted <BOOL>
*
* Example:
* [_mast] call acrex_relay_fnc_removeRelay
*
* Public: Yes
*/

params [ ["_object", objNull, [objNull]] ];

if !(isServer) exitWith {
    [ QGVAR(removeRelay), [_object] ] call CBA_fnc_serverEvent;
    true
};

private _relays = (missionNamespace getVariable [QGVAR(relays), []]) select {
    private _relayObject = _x get "object";
    !isNull _relayObject && { _relayObject isNotEqualTo _object }
};
missionNamespace setVariable [ QGVAR(relays), _relays, true ];

true
