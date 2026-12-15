#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the ACRE2 radio IDs of a relay: its "radio" setting, if set, otherwise the radios mounted in the racks of
* its rack object. The first one is the relay's radio (power, on/off state, sensitivity).
* Reads ACRE2's rack data directly (acre_sys_rack_fnc_getMountedRadio), so it works on every client; cached 1 s.
*
* Arguments:
* 0: Relay <HASHMAP>
*
* Return Value:
* Radio IDs, lower case <ARRAY of STRING>
*
* Example:
* [_relay] call acrex_relay_fnc_getRelayRadios
*
* Public: No
*/

params ["_relay"];

private _radio = _relay getOrDefault ["radio", ""];
if (_radio isNotEqualTo "") exitWith { [toLower _radio] };

private _rackObject = _relay getOrDefault ["rackObject", objNull];
if (isNull _rackObject) exitWith { [] };

private _id = _relay get "id";
(GVAR(radioCache) getOrDefault [_id, [-1, []]]) params ["_time", "_radios"];
if (diag_tickTime - _time < 1) exitWith { _radios };

_radios = ([_rackObject] call acre_sys_rack_fnc_getVehicleRacks) apply { toLower ([_x] call acre_sys_rack_fnc_getMountedRadio) };
// empty rack: ""; a radio that has no ID yet: its class, which ACRE2 can't be asked about
_radios = _radios select { "_id_" in _x };
GVAR(radioCache) set [_id, [diag_tickTime, _radios]];

_radios
