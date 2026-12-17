#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns whether a Radio Station Rack has no radio in it, and none on its way in. The same on every machine.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* Empty <BOOL>
*
* Example:
* [_box] call acrex_racks_fnc_isEmpty
*
* Public: Yes
*/

params [["_object", objNull, [objNull]]];

(_object getVariable [QGVAR(slots), []]) findIf { (_x select SLOT_STATE) in [STATE_MOUNTING, STATE_MOUNTED] } == -1
