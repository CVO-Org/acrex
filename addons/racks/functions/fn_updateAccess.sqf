#include "..\script_component.hpp"

/*
* Author: Zorn
* Players can reach the ACRE2 racks of an open Radio Station Rack and not those of a closed one: the rack state "allowed" holds
* "external" or nothing. ACRE2 has no function for this, the state is its own. Server only.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_box] call acrex_racks_fnc_updateAccess
*
* Public: No
*/

params ["_object"];

private _wanted = [[], ["external"]] select (_object getVariable [QGVAR(open), true]);
{
    private _allowed = [_x, "getState", "allowed"] call acre_sys_data_fnc_dataEvent;
    // nil: ACRE2 hasn't set the rack up yet
    if (!isNil "_allowed" && { _allowed isNotEqualTo _wanted }) then {
        [_x, "setState", ["allowed", _wanted]] call acre_sys_data_fnc_dataEvent;
    };
} forEach ([_object] call acre_sys_rack_fnc_getVehicleRacks);
