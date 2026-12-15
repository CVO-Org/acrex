#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the radio over which a relay forwards a frequency: its power and sensitivity count for the relay.
* The one place that decides whether a relay forwards a frequency, for single relays and for chains - every relay of a
* chain has to. It has to receive (acrex_relay_fnc_canReceive) and to send (acrex_relay_fnc_canSend); at the moment a
* relay that works forwards every frequency.
*
* Arguments:
* 0: Relay <HASHMAP>
* 1: Frequency in MHz <NUMBER>
* 2: Receiving radio ID, "" for no certain call <STRING>
* 3: Transmitting radio ID, "" for no certain call <STRING>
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

if !([_relay, _frequency, _rxId, _txId] call FUNC(canReceive) && { [_relay, _frequency] call FUNC(canSend) }) exitWith { nil };

([_relay] call FUNC(getRelayRadios)) param [0, ""]
