#include "..\script_component.hpp"

/*
* Author: Zorn
* The line "Forwarding" in the window of the Zeus module (acrex_racks_fnc_addEditLine): Simple or Tuned, for racks that have a Relay Mode.
*
* Arguments:
* 0: Radio Station Rack <OBJECT>
*
* Return Value:
* [label, options [[value, text], ...], current value], [] for a rack that can't relay <ARRAY>
*
* Example:
* [_box] call acrex_relay_fnc_getEditLine
*
* Public: No
*/

params ["_object"];

if !("relay" in ([_object] call EFUNC(racks,getModes))) exitWith { [] };

// it only is a relay once one of its slots has been in Relay Mode (acrex_relay_fnc_followRack)
private _relay = ((call FUNC(getRelays)) select { (_x get "object") isEqualTo _object }) param [0, createHashMap];
private _mode = _relay getOrDefault ["mode", _object getVariable [QGVAR(mode), MODE_SIMPLE]];

[localize LSTRING(attr_mode), [[MODE_SIMPLE, localize LSTRING(attr_mode_simple)], [MODE_TUNED, localize LSTRING(attr_mode_tuned)]], _mode]
