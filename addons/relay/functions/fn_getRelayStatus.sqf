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
*   "active"  - not switched off by acrex_relay_fnc_setRelayActive and not destroyed <BOOL>
*   "works"   - forwards transmissions right now <BOOL>
*   "radio"   - ACRE2 radio ID of the relay's radio, "" without one <STRING>
*   "radioOn" - that radio is switched on <BOOL>
*   "antenna" - ACRE2 antenna class, "" for a ground spike relay without a connected ground spike <STRING>
*   "height"  - antenna height above the relay's position or the ground spike, in metres <NUMBER>
*   "groundSpike" - connected ground spike, objNull without one <OBJECT>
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

private _radio = ([_relay] call FUNC(getRelayRadios)) param [0, ""];
private _radioOn = false;
if (_radio isNotEqualTo "") then {
    // nil for a radio ACRE2 doesn't know
    private _state = [_radio, "getOnOffState"] call acre_sys_data_fnc_dataEvent;
    _radioOn = !isNil "_state" && { _state isEqualTo 1 };
};

private _antenna = _relay get "antenna";
private _height = _relay get "height";
private _gsa = objNull;
if (_relay get "groundSpike") then {
    _gsa = [_relay] call FUNC(getRelayGroundSpike);
    _antenna = getText (configOf _gsa >> "AcreComponents" >> "componentName");
    _height = getNumber (configFile >> "CfgAcreComponents" >> _antenna >> "height");
};

createHashMapFromArray [
    ["active",  [_object] call FUNC(isRelayActive)],
    ["works",   SET(enabled) && { [_relay, "", ""] call FUNC(isRelayUsable) }],     // no radio pair: the relay's own state only
    ["radio",   _radio],
    ["radioOn", _radioOn],
    ["antenna", _antenna],
    ["height",  _height],
    ["groundSpike", _gsa]
]
