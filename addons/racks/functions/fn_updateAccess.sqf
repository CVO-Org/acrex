#include "..\script_component.hpp"

/*
* Author: Zorn
* Who can use the radios of a Radio Station Rack: players beside it while it is open, but nobody a radio in Relay Mode. The state
* "allowed" of its ACRE2 rack holds "external" or nothing. ACRE2 has no function for this, the state is its own. Server only.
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

private _open = _object getVariable [QGVAR(open), true];
{
    private _rack = _x select SLOT_RACK;
    if (_rack isEqualTo "") then { continue };

    private _wanted = [[], ["external"]] select (_open && { ([_object, _forEachIndex] call FUNC(getMode)) isNotEqualTo MODE_RELAY });
    private _allowed = [_rack, "getState", "allowed"] call acre_sys_data_fnc_dataEvent;
    // nil: ACRE2 hasn't set the rack up yet
    if (!isNil "_allowed" && { _allowed isNotEqualTo _wanted }) then {
        [_rack, "setState", ["allowed", _wanted]] call acre_sys_data_fnc_dataEvent;
    };
} forEach (_object getVariable [QGVAR(slots), []]);
