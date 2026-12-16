#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns what a relay forwards right now, from its radios that are on. Nothing when the relay doesn't work.
*
* Arguments:
* 0: Relay <HASHMAP>
*
* Return Value:
* [[lowest, highest frequency in MHz], ...], both the same for a single frequency (mode "tuned") <ARRAY>
*
* Example:
* [_relay] call acrex_relay_fnc_getForwarded
*
* Public: No
*/

params ["_relay"];

if !([_relay, "", ""] call FUNC(isRelayUsable)) exitWith { [] };

private _tuned = (_relay getOrDefault ["mode", MODE_SIMPLE]) isEqualTo MODE_TUNED;
private _radios = [_relay] call FUNC(getForwardRadios);
if (_radios isEqualTo []) exitWith {
    // works without a radio: mode "simple"
    [[0, FREQUENCY_ANY]]
};

private _forwarded = [];
{
    private _range = [_x] call FUNC(getRadioRange);
    if (_range isEqualTo [] || { !([_x] call FUNC(isRadioOn)) }) then { continue };
    if (_tuned) then {
        private _frequency = [_x] call FUNC(getRadioFrequency);
        if (_frequency < 0) then { continue };
        _range = [_frequency, _frequency];
    };
    _forwarded pushBackUnique _range;
} forEach _radios;

_forwarded
