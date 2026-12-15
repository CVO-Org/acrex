#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the signal from one relay to another from this client's map (acrex_relay_fnc_checkLinks). Calculates nothing.
*
* Arguments:
* 0: ID of the sending relay <NUMBER>
* 1: ID of the receiving relay <NUMBER>
* 2: Frequency in MHz <NUMBER>
*
* Return Value:
* Signal in dBm, -999 without any, -992 while unknown <NUMBER>
*
* Example:
* [0, 1, 60] call acrex_relay_fnc_getLink
*
* Public: No
*/

params ["_from", "_to", "_frequency"];

(GVAR(links) getOrDefault [[_from, _to, _frequency], [SIGNAL_PENDING]]) select 0
