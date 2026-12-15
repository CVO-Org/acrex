#include "..\script_component.hpp"

/*
* Author: Zorn
* The antennas of a radio as ACRE2 finds them (acre_sys_components_fnc_findAntenna), cached for ANTENNA_CACHE_TIME:
* a transmitter is asked for once per receiver and relay.
*
* Arguments:
* 0: Radio ID <STRING>
*
* Return Value:
* Antennas: [[class, object, position ASL, direction], ...] <ARRAY>
*
* Example:
* ["acre_prc152_id_1"] call acrex_relay_fnc_getAntennas
*
* Public: No
*/

params ["_radioId"];

(GVAR(antennaCache) getOrDefault [_radioId, [-1, []]]) params ["_time", "_antennas"];
if (diag_tickTime - _time < ANTENNA_CACHE_TIME) exitWith { _antennas };

_antennas = [_radioId] call acre_sys_components_fnc_findAntenna;
GVAR(antennaCache) set [_radioId, [diag_tickTime, _antennas]];

_antennas
