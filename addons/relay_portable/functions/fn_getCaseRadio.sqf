#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the radios mounted in the racks of a relay case. The relay works over one of them: the one connected to a
* ground spike, whichever rack it is in.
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

private _radios = (([_case] call acre_sys_rack_fnc_getVehicleRacks) apply { [_x] call acre_sys_rack_fnc_getMountedRadio }) select { _x isNotEqualTo "" };

private _connected = _case getVariable [QGVAR(connectedRadio), ""];
if !(_connected in _radios) exitWith { _radios };

[_connected] + (_radios - [_connected])
