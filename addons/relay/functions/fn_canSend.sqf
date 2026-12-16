#include "..\script_component.hpp"

/*
* Author: Zorn
* Checks whether a relay that can receive (acrex_relay_fnc_canReceive) can also send over one of its radios. The one place for
* this question (acrex_relay_fnc_getForwardRadio asks it for single relays and for chains).
*
* Arguments:
* 0: Relay <HASHMAP>
* 1: Frequency in MHz <NUMBER>
* 2: Radio ID, "" for a relay without radio <STRING>
*
* Return Value:
* Can send <BOOL>
*
* Example:
* [_relay, 59.375, "acre_prc117f_id_1"] call acrex_relay_fnc_canSend
*
* Public: No
*/

params ["_relay", "", "_radio"];

([_relay, _radio] call FUNC(getRelayPower)) > 0
