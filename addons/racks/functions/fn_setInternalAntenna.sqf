#include "..\script_component.hpp"

/*
* Author: Zorn
* Takes the vehicle antenna off an ACRE2 rack when the radio's own one should count (acrex_racks_antenna). Server only.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Rack ID <STRING>
*
* Return Value:
* None
*
* Example:
* [_box, "acre_vrc110_id_1"] call acrex_racks_fnc_setInternalAntenna
*
* Public: No
*/

params ["_object", "_rack"];

if ((_object getVariable [QGVAR(antenna), ANTENNA_RADIO]) isEqualTo ANTENNA_RACK) exitWith {};

private _connected = [_rack] call acre_sys_components_fnc_getAllConnectedComponents;
if (isNil "_connected") exitWith {};

{
    _x params ["_connector", "_data"];
    private _isAntenna = getNumber (configFile >> "CfgAcreComponents" >> (_data select 0) >> "type") == ACRE_COMPONENT_ANTENNA;
    if (_isAntenna) then { [_rack, _connector] call acre_sys_components_fnc_detachComponent };
} forEach _connected;
