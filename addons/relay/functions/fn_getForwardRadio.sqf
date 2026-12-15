#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the radio over which a relay forwards a frequency: the first one that is on and
* - mode "simple": has the frequency in its range (acrex_relay_fnc_getRadioRange)
* - mode "tuned": is set to the frequency.
* Its power and sensitivity count for the relay. A relay without radio and racks needs none in mode "simple" and forwards
* every frequency, in mode "tuned" it forwards nothing; one with racks doesn't forward until its radio is there.
* Nothing is forwarded when one of the relay's own radios is the transmitter or the receiver.
*
* Arguments:
* 0: Relay <HASHMAP>
* 1: Frequency in MHz <NUMBER>
* 2: Receiving radio ID <STRING>
* 3: Transmitting radio ID <STRING>
*
* Return Value:
* Radio ID, "" for a relay that needs none, nil when the relay doesn't forward this <STRING>
*
* Example:
* [_relay, 59.375, "acre_prc152_id_2", "acre_prc152_id_1"] call acrex_relay_fnc_getForwardRadio
*
* Public: No
*/

params ["_relay", "_frequency", "_rxId", "_txId"];

private _tuned = (_relay getOrDefault ["mode", MODE_SIMPLE]) isEqualTo MODE_TUNED;
private _radios = [_relay] call FUNC(getRelayRadios);
if (_radios isEqualTo []) exitWith {
    if (!_tuned && { isNull (_relay getOrDefault ["rackObject", objNull]) }) then { "" } else { nil }
};
if (toLower _rxId in _radios || { toLower _txId in _radios }) exitWith { nil };

private _index = _radios findIf {
    private _range = [_x] call FUNC(getRadioRange);
    _range isNotEqualTo [] && {
        if (_tuned) then {
            abs (([_x] call FUNC(getRadioFrequency)) - _frequency) < FREQUENCY_MATCH
        } else {
            _frequency >= (_range select 0) && { _frequency <= (_range select 1) }
        }
    } && { [_x] call FUNC(isRadioOn) }
};
if (_index == -1) exitWith { nil };

_radios select _index
