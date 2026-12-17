#include "..\script_component.hpp"

/*
* Author: Zorn
* Removes an ACRE2 rack from an object on the server. The radio has to be out: ACRE2 deletes a radio that is in no rack and
* no inventory. ACRE2's own function (acre_api_fnc_removeRackFromVehicle) does the same on a player's machine.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Rack ID <STRING>
*
* Return Value:
* None
*
* Example:
* [_box, "acre_vrc110_id_1"] call acrex_racks_fnc_removeRack
*
* Public: No
*/

params ["_object", "_rack"];

private _mounted = [_rack] call acre_sys_rack_fnc_getMountedRadio;
if (_mounted isNotEqualTo "") then { [_rack, _mounted] call FUNC(emptyRack) };

private _racks = +([_object] call acre_sys_rack_fnc_getVehicleRacks);
_object setVariable ["acre_sys_rack_vehicleRacks", _racks - [_rack], true];

// ACRE2 keeps the objects of all racks in this place
{
    if (typeOf _x == _rack) exitWith { deleteVehicle _x };
} forEach (nearestObjects [[-1000, -1000], ["ACRE_baseRack"], 1, true]);

[_object] call FUNC(announceRacks);
[QGVAR(rackRemoved), [_rack]] call CBA_fnc_globalEvent;
