#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the radios a relay can forward over: all of its radios. A ground spike relay only has the one connected to a
* ground spike, the others have no antenna; while none is connected (the relay doesn't work then), its first radio.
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
if (count _radios < 2 || { !(_relay getOrDefault ["groundSpike", false]) }) exitWith { _radios };

private _connected = _radios findIf { !isNull ([_x] call FUNC(getRadioGroundSpike)) };
_radios select [_connected max 0, 1]
