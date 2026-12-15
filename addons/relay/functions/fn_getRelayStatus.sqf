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
*   "radios"   - ACRE2 radio IDs of all its radios <ARRAY>
*   "radioOn"  - at least one of its radios is switched on <BOOL>
*   "antenna"  - ACRE2 antenna class <STRING>
*   "height"   - antenna height above the relay's position, in metres <NUMBER>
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

createHashMapFromArray [
    ["active",   [_object] call FUNC(isRelayActive)],
    ["works",    SET(enabled) && { [_relay, "", ""] call FUNC(isRelayUsable) }],     // no radio pair: the relay's own state only
    ["mode",     _relay getOrDefault ["mode", MODE_SIMPLE]],
    ["forwards", [_relay] call FUNC(getForwarded)],
    ["radio",    _radios param [0, ""]],
    ["radios",   _radios],
    ["radioOn",  _radios findIf { [_x] call FUNC(isRadioOn) } != -1],
    ["antenna",  _relay get "antenna"],
    ["height",   _relay get "height"]
]
