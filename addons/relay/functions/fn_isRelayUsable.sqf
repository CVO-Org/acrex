#include "..\script_component.hpp"

/*
* Author: Zorn
* Checks whether a relay can forward a transmission between two radios, on any frequency (for one frequency:
* acrex_relay_fnc_getForwardRadio): it is switched on, its object is alive, one of its radios is on and known to ACRE2
* (a relay without radio and racks needs none, except in mode "tuned"; one with racks doesn't work until its radio is there),
* and neither radio is one of the relay's own radios (any of its racks, in a Radio Station Rack also those in Radio Operator Mode).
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
if (_radios isEqualTo []) exitWith {
    isNull (_relay getOrDefault ["rackObject", objNull]) && { (_relay getOrDefault ["mode", MODE_SIMPLE]) isNotEqualTo MODE_TUNED }
};

// someone transmits over one of the relay's radios, or one of them is the receiver: only the direct path counts
private _own = _radios;
private _rackObject = _relay getOrDefault ["rackObject", objNull];
if ([_rackObject] call EFUNC(racks,isRack)) then { _own = [_rackObject] call EFUNC(racks,getRadios) };
if (toLower _rxId in (_own - [""]) || { toLower _txId in (_own - [""]) }) exitWith { false };

([_relay] call FUNC(getForwardRadios)) findIf { [_x] call FUNC(isRadioOn) } != -1
