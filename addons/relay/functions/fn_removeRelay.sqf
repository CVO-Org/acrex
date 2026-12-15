#include "..\script_component.hpp"

/*
* Author: Zorn
* Removes the relay from an object. Runs on the server; called elsewhere, it is sent to the server.
* The terminal the relay created (acrex_relay_fnc_createRackObject) stays with its racks and radios, unless the second
* argument is true. A kept terminal is used again when the object becomes a relay again (acrex_relay_fnc_addRelay).
* Relays whose object was deleted are dropped by acrex_relay_fnc_checkRelays.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Also delete the terminal with its racks and radios <BOOL> (default: false)
*
* Return Value:
* Accepted <BOOL>
*
* Example:
* [_mast] call acrex_relay_fnc_removeRelay
* [_mast, true] call acrex_relay_fnc_removeRelay
*
* Public: Yes
*/

params [ ["_object", objNull, [objNull]], ["_deleteTerminal", false, [false]] ];

if !(isServer) exitWith {
    [ QGVAR(removeRelay), [_object, _deleteTerminal] ] call CBA_fnc_serverEvent;
    true
};

private _relays = missionNamespace getVariable [QGVAR(relays), []];
private _index = _relays findIf { (_x get "object") isEqualTo _object };
if (isNull _object || { _index == -1 }) exitWith { false };

private _relay = _relays deleteAt _index;
missionNamespace setVariable [ QGVAR(relays), _relays, true ];

if (_deleteTerminal) then { deleteVehicle (_relay get "ownRackObject") };
[ QGVAR(removed), [_object, _relay get "id"] ] call CBA_fnc_globalEvent;

true
