#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the state of a relay. Works on every client.
*
* Arguments:
* 0: Object of the relay <OBJECT>
*
* Return Value:
* Empty if the object is no relay, otherwise <HASHMAP>:
*   "active"      - switched on and not destroyed <BOOL>
*   "works"       - forwards transmissions: active, its radio (if it has any) is on, and a ground spike relay is
*                   connected <BOOL>
*   "radio"       - ACRE2 radio ID of the relay's radio, "" without one <STRING>
*   "groundSpike" - connected ground spike, objNull without one <OBJECT>
*   "antenna"     - ACRE2 antenna class, "" while a ground spike relay is not connected <STRING>
*   "height"      - antenna height above the ground spike or the relay's position, in metres <NUMBER>
*
* Example:
* [cursorObject] call acrex_relay_fnc_getRelayStatus
*
* Public: Yes
*/

params [ ["_object", objNull, [objNull]] ];

private _relays = call FUNC(getRelays);
private _index = _relays findIf { (_x get "object") isEqualTo _object };
if (isNull _object || { _index == -1 }) exitWith { createHashMap };
private _relay = _relays select _index;

private _needsSpike = _relay get "groundSpike";
private _gsa = if (_needsSpike) then { [_relay] call FUNC(getRelayGroundSpike) } else { objNull };
private _antenna = _relay get "antenna";
private _height = _relay get "height";
if (_needsSpike) then {
    _antenna = getText (configOf _gsa >> "AcreComponents" >> "componentName");
    _height = getNumber (configFile >> "CfgAcreComponents" >> _antenna >> "height");
};

createHashMapFromArray [
    ["active",      [_object] call FUNC(isRelayActive)],
    ["works",       [_relay, "", ""] call FUNC(isRelayUsable)],     // no radio pair: the relay's own state only
    ["radio",       ([_relay] call FUNC(getRelayRadios)) param [0, ""]],
    ["groundSpike", _gsa],
    ["antenna",     _antenna],
    ["height",      _height]
]
