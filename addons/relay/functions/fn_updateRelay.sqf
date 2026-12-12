#include "..\script_component.hpp"

/*
* Author: Zorn
* Changes single settings of an existing relay and keeps the rest (id, active state, ...).
* Runs on the server; called elsewhere, it is sent to the server.
*
* Arguments:
* 0: Object of the relay <OBJECT>
* 1: Settings to change <HASHMAP or ARRAY of [key, value]> - keys as in acrex_relay_fnc_addRelay
*
* Return Value:
* Accepted <BOOL>
*
* Example:
* [_mast, [["radio", "acre_prc117f_id_3"]]] call acrex_relay_fnc_updateRelay
*
* Public: Yes
*/

params [
    ["_object", objNull, [objNull]],
    ["_settings", createHashMap, [createHashMap, []]]
];

if (isNull _object) exitWith { false };

if !(isServer) exitWith {
    [ QGVAR(updateRelay), [_object, _settings] ] call CBA_fnc_serverEvent;
    true
};

if (_settings isEqualType []) then { _settings = createHashMapFromArray _settings; };

private _relays = (missionNamespace getVariable [QGVAR(relays), []]) select { !isNull (_x get "object") };
private _index = _relays findIf { (_x get "object") isEqualTo _object };
if (_index == -1) exitWith { false };

// id and object stay
_settings deleteAt "id";
_settings deleteAt "object";
(_relays select _index) merge [_settings, true];
missionNamespace setVariable [ QGVAR(relays), _relays, true ];

true
