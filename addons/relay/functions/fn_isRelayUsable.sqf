#include "..\script_component.hpp"

/*
* Author: Zorn
* Checks whether a relay can forward a transmission between two radios:
* it is switched on, its object is alive, its radio is on and known to ACRE2 (a relay without radio and racks, set up by
* a script, needs none; one with racks doesn't work until its radio is there),
* and neither radio is one of the relay's own radios (any of its racks).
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

private _radios = [_relay] call FUNC(getRelayRadios);
// a ground spike relay works only with a radio connected to a ground spike
if ((_relay getOrDefault ["groundSpike", false]) && { isNull ([_relay] call FUNC(getRelayGroundSpike)) }) exitWith { false };
if (_radios isEqualTo []) exitWith { isNull (_relay getOrDefault ["rackObject", objNull]) };

// someone transmits over one of the relay's radios, or one of them is the receiver: only the direct path counts
if (toLower _rxId in _radios || { toLower _txId in _radios }) exitWith { false };

// nil for a radio ACRE2 no longer knows (e.g. racks removed by ACRE2 after the object was destroyed)
private _state = [_radios select 0, "getOnOffState"] call acre_sys_data_fnc_dataEvent;
!isNil "_state" && { _state isEqualTo 1 }
