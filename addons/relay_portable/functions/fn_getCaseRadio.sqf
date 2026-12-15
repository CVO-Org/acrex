#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the radios mounted in the racks of a relay case.
*
* Arguments:
* 0: Relay case <OBJECT>
*
* Return Value:
* Radio IDs of the mounted radios, the relay's radio first <ARRAY of STRING>
*
* Example:
* ([_case] call acrex_relay_portable_fnc_getCaseRadio) param [0, ""]
*
* Public: No
*/

params [["_case", objNull, [objNull]]];

if (isNull _case) exitWith { [] };

(([_case] call acre_sys_rack_fnc_getVehicleRacks) apply { [_x] call acre_sys_rack_fnc_getMountedRadio }) select { _x isNotEqualTo "" }
