#include "..\script_component.hpp"

/*
* Author: Zorn
* Whether an object is a Radio Station Rack.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* Radio Station Rack <BOOL>
*
* Example:
* [cursorObject] call acrex_racks_fnc_isRack
*
* Public: Yes
*/

params [["_object", objNull, [objNull]]];

!isNil { _object getVariable QGVAR(slots) }
