#include "..\script_component.hpp"

/*
* Author: Zorn
* The antenna a radio has when it is carried (ACRE2 component), whatever is connected to it now.
*
* Arguments:
* 0: Radio ID <STRING>
*
* Return Value:
* ACRE2 component, "" without one <STRING>
*
* Example:
* ["acre_prc152_id_1"] call acrex_racks_fnc_getOwnAntenna
*
* Public: No
*/

params ["_radio"];

private _components = configFile >> "CfgAcreComponents";
private _defaults = (getArray (_components >> ([_radio] call acre_api_fnc_getBaseRadio) >> "defaultComponents")) apply { _x select 1 };
_defaults param [_defaults findIf { getNumber (_components >> _x >> "type") == ACRE_COMPONENT_ANTENNA }, ""]
