/*
* Author: Zorn
* The rack radios of a relay that have their ACRE2 ID. Right after the rack was added the radio is listed without one
* ("acre_prc117f") for a few seconds; asking ACRE2 for its state then only writes warnings.
*
* Arguments:
* 0: Relay <HASHMAP>
*
* Return Value:
* Radio IDs <ARRAY>
*
* Example:
* [_relay] call mptest_fnc_rackRadios;
*
* Public: No
*/

(_this call acrex_relay_fnc_getRelayRadios) select { "_id_" in _x }
