#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the radios a relay can forward over: all of its radios - but for a ground spike relay only the first one, which
* is the one connected to the ground spike (acrex_relay_fnc_getRelayGroundSpike).
* Which of them forwards a frequency: acrex_relay_fnc_getForwardRadio.
*
* Arguments:
* 0: Relay <HASHMAP>
*
* Return Value:
* ACRE2 radio IDs, switched on or not <ARRAY of STRINGs>
*
* Example:
* [_relay] call acrex_relay_fnc_getForwardRadios
*
* Public: No
*/

params ["_relay"];

private _radios = [_relay] call FUNC(getRelayRadios);
if (_relay getOrDefault ["groundSpike", false]) exitWith { _radios select [0, 1] };

_radios
