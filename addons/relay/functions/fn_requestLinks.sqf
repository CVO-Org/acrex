#include "..\script_component.hpp"

/*
* Author: Zorn
* Tells the map of the relays that the links on a frequency are needed now. A frequency the map doesn't have yet, or
* another signal model than the map's, is looked at right away instead of at the next check.
*
* Arguments:
* 0: Frequency in MHz <NUMBER>
*
* Return Value:
* None
*
* Example:
* [60] call acrex_relay_fnc_requestLinks
*
* Public: No
*/

params ["_frequency"];

private _known = _frequency in GVAR(linkFrequencies);
GVAR(linkFrequencies) set [_frequency, diag_tickTime];

if (
    _known
    && { GVAR(linkSettings) isEqualTo [acre_sys_signal_signalModel, acre_sys_signal_terrainScaling, acre_sys_signal_omnidirectionalRadios] }
) exitWith {};

call FUNC(checkLinks);
