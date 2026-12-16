#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the station name of a Radio Station Rack. The same on every machine.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* Name <STRING>
*
* Example:
* [_box] call acrex_racks_fnc_getName
*
* Public: Yes
*/

params [["_object", objNull, [objNull]]];

_object getVariable [QGVAR(name), ""]
