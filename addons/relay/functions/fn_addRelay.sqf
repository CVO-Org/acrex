#include "..\script_component.hpp"

/*
* Author: Zorn
* Turns an object into a radio relay. Runs on the server; called elsewhere, it is sent to the server.
* A relay forwards every frequency (v1: "Relay - Open").
* Adding an object that already is a relay changes only the settings given; its id and on/off state stay
* (an init field runs again for every player joining - it must not switch on a relay that was switched off).
* Use acrex_relay_fnc_setRelayActive to switch it.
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
*    "groundSpike" - the antenna is the ACRE2 ground spike connected to the relay's radio: its position and antenna
*                    class count, "antenna" and "height" not; without a connected ground spike the relay does
*                    not work <BOOL> (default: false)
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

private _relays = (missionNamespace getVariable [QGVAR(relays), []]) select { !isNull (_x get "object") };

private _index = _relays findIf { (_x get "object") isEqualTo _object };
if (_index != -1) exitWith {
    _settings deleteAt "id";
    _settings deleteAt "object";
    _settings deleteAt "active";
    (_relays select _index) merge [_settings, true];
    missionNamespace setVariable [ QGVAR(relays), _relays, true ];
    true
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
    ["active",      _settings getOrDefault ["active",      true]],
    ["groundSpike", _settings getOrDefault ["groundSpike", false]]
];
GVAR(nextRelayId) = GVAR(nextRelayId) + 1;

_relays pushBack _relay;
missionNamespace setVariable [ QGVAR(relays), _relays, true ];

true
