#include "..\script_component.hpp"

/*
* Author: Zorn
* Checks whether a relay can forward a transmission between two radios:
* it is switched on, its object is alive, its radio (if any) is on, and neither radio is the relay's own radio.
*
* Arguments:
* 0: Relay <HASHMAP>
* 1: Receiving radio ID <STRING>
* 2: Transmitting radio ID <STRING>
*
* Return Value:
* Usable <BOOL>
*
* Example:
* [_relay, "acre_prc152_id_2", "acre_prc152_id_1"] call acrex_relay_fnc_isRelayUsable
*
* Public: No
*/

params ["_relay", "_rxId", "_txId"];

if !(_relay get "active") exitWith { false };
if !(alive (_relay get "object")) exitWith { false };

private _radio = ([_relay] call FUNC(getRelayRadios)) param [0, ""];
if (_radio isEqualTo "") exitWith { true };

// someone transmits over the relay's radio, or the relay's radio is the receiver: only the direct path counts
if (_radio in [toLower _rxId, toLower _txId]) exitWith { false };

([_radio, "getOnOffState"] call acre_sys_data_fnc_dataEvent) isEqualTo 1
