#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the ACRE2 ground spike antenna connected to a radio of a relay (acrex_relay_fnc_getForwardRadios).
*
* Arguments:
* 0: Relay <HASHMAP>
*
* Return Value:
* Ground spike, objNull without a radio or a connected ground spike <OBJECT>
*
* Example:
* [_relay] call acrex_relay_fnc_getRelayGroundSpike
*
* Public: No
*/

params ["_relay"];

private _radio = ([_relay] call FUNC(getForwardRadios)) param [0, ""];
if (_radio isEqualTo "") exitWith { objNull };

[_radio] call FUNC(getRadioGroundSpike)
