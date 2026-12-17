#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the radios mounted in a Radio Station Rack, one entry per slot. The same on every machine.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* Radio IDs, "" for a slot without a radio <ARRAY>
*
* Example:
* [_box] call acrex_racks_fnc_getRadios
*
* Public: Yes
*/

params [["_object", objNull, [objNull]]];

(_object getVariable [QGVAR(slots), []]) apply { ["", _x select SLOT_RADIO] select ((_x select SLOT_STATE) == STATE_MOUNTED) }
