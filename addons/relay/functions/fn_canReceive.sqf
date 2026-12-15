#include "..\script_component.hpp"

/*
* Author: Zorn
* Checks whether a relay can receive a transmission to forward it. The one place for this question
* (acrex_relay_fnc_getForwardRadio asks it for single relays and for chains).
*
* Arguments:
* 0: Relay <HASHMAP>
* 1: Frequency in MHz <NUMBER>
* 2: Receiving radio ID, "" for no certain call <STRING>
* 3: Transmitting radio ID, "" for no certain call <STRING>
*
* Return Value:
* Can receive <BOOL>
*
* Example:
* [_relay, 59.375, "acre_prc152_id_2", "acre_prc152_id_1"] call acrex_relay_fnc_canReceive
*
* Public: No
*/

params ["_relay", "", "_rxId", "_txId"];

[_relay, _rxId, _txId] call FUNC(isRelayUsable)
