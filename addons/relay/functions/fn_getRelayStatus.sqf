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
*   "active"   - not switched off by acrex_relay_fnc_setRelayActive and not destroyed <BOOL>
*   "works"    - forwards transmissions right now <BOOL>
*   "mode"     - "simple" or "tuned", see acrex_relay_fnc_addRelay <STRING>
*   "forwards" - what it forwards right now: [[lowest, highest frequency in MHz], ...], both the same for a single
*                frequency <ARRAY>
*   "radio"    - ACRE2 radio ID of the relay's first radio, "" without one <STRING>
*   "radios"   - ACRE2 radio IDs of all its radios, in a Radio Station Rack also those in Radio Operator Mode <ARRAY>
*   "radioOn"  - at least one of its radios is switched on <BOOL>
*   "antenna"  - ACRE2 antenna class, "" for a Radio Station Rack without a radio, or a ground spike relay without a connected
*                ground spike. In a rack the one of its first radio in Relay Mode, else of its first radio <STRING>
*   "height"   - antenna height above the relay's position or the ground spike, in metres <NUMBER>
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

private _radios = [_relay] call FUNC(getRelayRadios);
private _forwardRadios = [_relay] call FUNC(getForwardRadios);

private _antenna = _relay get "antenna";
private _height = _relay get "height";
private _gsa = objNull;
private _rackObject = _relay getOrDefault ["rackObject", objNull];
if ([_rackObject] call EFUNC(racks,isRack)) then {
    // the checks also tell about a radio that isn't in Relay Mode
    private _mounted = [_rackObject, true] call EFUNC(racks,getRelayRadios);
    _radios = _mounted apply { _x select 0 };
    private _first = _mounted findIf { (_x select 0) in _forwardRadios };
    (_mounted param [_first max 0, []]) params ["", ["_rackAntenna", ""], "", "", ["_external", objNull]];
    _antenna = _rackAntenna;
    // connected before a radio is in
    if (_mounted isEqualTo []) then {
        _external = [_rackObject] call EFUNC(racks,getExternalAntenna);
        _antenna = getText (configFile >> QEGVAR(racks,antennas) >> typeOf _external >> "component");
    };
    _height = getNumber (configFile >> "CfgAcreComponents" >> _antenna >> "height");
    _gsa = _external;
};
if (_relay get "groundSpike") then {
    _gsa = [_relay] call FUNC(getRelayGroundSpike);
    _antenna = getText (configOf _gsa >> "AcreComponents" >> "componentName");
    _height = getNumber (configFile >> "CfgAcreComponents" >> _antenna >> "height");
};

createHashMapFromArray [
    ["active",   [_object] call FUNC(isRelayActive)],
    ["works",    SET(enabled) && { [_relay, "", ""] call FUNC(isRelayUsable) }],     // no radio pair: the relay's own state only
    ["mode",     _relay getOrDefault ["mode", MODE_SIMPLE]],
    ["forwards", [_relay] call FUNC(getForwarded)],
    ["radio",    _forwardRadios param [0, ""]],
    ["radios",   _radios],
    ["radioOn",  _forwardRadios findIf { [_x] call FUNC(isRadioOn) } != -1],
    ["antenna",  _antenna],
    ["height",   _height],
    ["groundSpike", _gsa]
]
