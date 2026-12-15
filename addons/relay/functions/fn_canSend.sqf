#include "..\script_component.hpp"

/*
* Author: Zorn
* Checks whether a relay that can receive (acrex_relay_fnc_canReceive) can also send what it received. The one place for
* this question (acrex_relay_fnc_getForwardRadio asks it for single relays and for chains).
*
* Arguments:
* 0: Relay <HASHMAP>
* 1: Frequency in MHz <NUMBER>
*
* Return Value:
* Can send <BOOL>
*
* Example:
* [_relay, 59.375] call acrex_relay_fnc_canSend
*
* Public: No
*/

params ["_relay"];

([_relay] call FUNC(getRelayPower)) > 0
