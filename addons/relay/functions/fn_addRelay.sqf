#include "..\script_component.hpp"

/*
* Author: Zorn
* Turns an object into a radio relay. Runs on the server; called elsewhere, it is sent to the server.
* It forwards what its radios can receive or are set to ("mode"). Without a radio: every frequency, or nothing when "tuned".
* Adding an object that already is a relay changes only the settings given; its id and on/off state stay
* (an init field runs again for every player joining - it must not switch on a relay that was switched off).
* Use acrex_relay_fnc_setRelayActive to switch it.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Settings <HASHMAP or ARRAY of [key, value]> (default: all defaults)
*    "name"        - name shown to players, e.g. by "Check relay" <STRING> (default: "", the object's name and map grid)
*    "antenna"     - ACRE2 antenna component class <STRING> (default: "ACRE_643CM_VHF_TNC")
*    "height"      - antenna height above the object's position, in metres <NUMBER> (default: 6)
*    "power"       - transmit power in mW, used when no radio is set <NUMBER> (default: 5000)
*    "mode"        - "simple": forwards everything in the frequency range of its radios (config acrex_relay_radios);
*                    "tuned": only the frequency each of its radios is set to <STRING> (default: "simple")
*    "radio"       - ACRE2 radio ID of the relay's radio: its power, on/off state and sensitivity count <STRING> (default: "")
*    "rackObject"  - object whose rack radios are the relay's radios, used without "radio" <OBJECT> (default: objNull)
*    "powerFactor" - multiplies the radio's power <NUMBER> (default: 1)
*    "active"      - relay on at start (scripts: acrex_relay_fnc_setRelayActive) <BOOL> (default: true)
*    "groundSpike" - the antenna is the ACRE2 ground spike connected to the relay's radio: its position and antenna
*                    class count, "antenna" and "height" not; without a connected ground spike the relay does
*                    not work <BOOL> (default: false)
*    Unknown keys and values of the wrong type are left out, with a warning in the server's RPT.
*
* CBA events, raised on every machine (id: the relay's number, also for objects that no longer exist):
*    "acrex_relay_added"         - [object, id]
*    "acrex_relay_activeChanged" - [object, active, id]
*    "acrex_relay_removed"       - [object, id]: acrex_relay_fnc_removeRelay or the object was deleted (then objNull)
*    "acrex_relay_destroyed"     - [object, id]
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

_settings = [_settings] call FUNC(checkSettings);

private _relays = missionNamespace getVariable [QGVAR(relays), []];

if (_relays findIf { (_x get "object") isEqualTo _object } != -1) exitWith {
    _settings deleteAt "active";
    [_object, _settings] call FUNC(updateRelay)
};

// terminal kept by acrex_relay_fnc_removeRelay
private _terminal = _object getVariable [QGVAR(rackObject), objNull];

private _id = GVAR(nextRelayId);
GVAR(nextRelayId) = _id + 1;

private _relay = createHashMapFromArray [
    ["id",             _id],
    ["object",         _object],
    ["name",           ""],
    ["antenna",        DEFAULT_ANTENNA],
    ["height",         DEFAULT_ANTENNA_HEIGHT],
    ["power",          DEFAULT_POWER],
    ["mode",           MODE_SIMPLE],
    ["radio",          ""],
    ["rackObject",     _terminal],
    ["powerFactor",    1],
    ["active",         true],
    ["groundSpike",    false],
    ["ownRackObject",  _terminal]   // created by acrex_relay_fnc_createRackObject
];
_relay merge [_settings, true];

_relays pushBack _relay;
missionNamespace setVariable [ QGVAR(relays), _relays, true ];
[ QGVAR(added), [_object, _id] ] call CBA_fnc_globalEvent;

true
