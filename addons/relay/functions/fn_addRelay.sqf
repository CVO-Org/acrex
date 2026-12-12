#include "..\script_component.hpp"

/*
* Author: Zorn
* Turns an object into a radio relay. Runs on the server; called elsewhere, it is sent to the server.
* A relay forwards every frequency (v1: "Relay - Open"). Adding an object that already is a relay replaces its settings.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Settings <HASHMAP or ARRAY of [key, value]> (default: all defaults)
*    "antenna"     - ACRE2 antenna component class <STRING> (default: "ACRE_643CM_VHF_TNC")
*    "height"      - antenna height above the object's position, in metres <NUMBER> (default: 6)
*    "power"       - transmit power in mW, used when no radio is set <NUMBER> (default: 5000)
*    "radio"       - ACRE2 radio ID of the relay's radio: its power, on/off state and sensitivity count <STRING> (default: "")
*    "rackObject"  - object whose rack radios are the relay's radios, used without "radio" <OBJECT> (default: objNull)
*    "powerFactor" - multiplies the radio's power <NUMBER> (default: 1)
*    "active"      - relay on at start <BOOL> (default: true)
*
* Return Value:
* Accepted <BOOL>
*
* Example:
* [_mast, [["height", 12], ["power", 20000]]] call acrex_relay_fnc_addRelay
*
* Public: Yes
*/

params [
    ["_object", objNull, [objNull]],
    ["_settings", createHashMap, [createHashMap, []]]
];

if (isNull _object) exitWith { false };

if !(isServer) exitWith {
    [ QGVAR(addRelay), [_object, _settings] ] call CBA_fnc_serverEvent;
    true
};

if (_settings isEqualType []) then { _settings = createHashMapFromArray _settings; };

private _relays = (missionNamespace getVariable [QGVAR(relays), []]) select {
    private _relayObject = _x get "object";
    !isNull _relayObject && { _relayObject isNotEqualTo _object }
};

private _relay = createHashMapFromArray [
    ["id",          GVAR(nextRelayId)],
    ["object",      _object],
    ["antenna",     _settings getOrDefault ["antenna",     DEFAULT_ANTENNA]],
    ["height",      _settings getOrDefault ["height",      DEFAULT_ANTENNA_HEIGHT]],
    ["power",       _settings getOrDefault ["power",       DEFAULT_POWER]],
    ["radio",       _settings getOrDefault ["radio",       ""]],
    ["rackObject",  _settings getOrDefault ["rackObject",  objNull]],
    ["powerFactor", _settings getOrDefault ["powerFactor", 1]],
    ["active",      _settings getOrDefault ["active",      true]]
];
GVAR(nextRelayId) = GVAR(nextRelayId) + 1;

_relays pushBack _relay;
missionNamespace setVariable [ QGVAR(relays), _relays, true ];

true
