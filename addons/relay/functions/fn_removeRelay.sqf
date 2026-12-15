#include "..\script_component.hpp"

/*
* Author: Zorn
* Removes the relay from an object. Runs on the server; called elsewhere, it is sent to the server.
* The rack object the relay created (acrex_relay_fnc_createRackObject) is deleted with its racks and radios.
* Relays whose object was deleted are dropped by acrex_relay_fnc_checkRelays.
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

private _relays = missionNamespace getVariable [QGVAR(relays), []];
private _index = _relays findIf { (_x get "object") isEqualTo _object };
if (isNull _object || { _index == -1 }) exitWith { false };

private _relay = _relays deleteAt _index;
missionNamespace setVariable [ QGVAR(relays), _relays, true ];

deleteVehicle (_relay get "ownRackObject");
[ QGVAR(removed), [_object, _relay get "id"] ] call CBA_fnc_globalEvent;

true
