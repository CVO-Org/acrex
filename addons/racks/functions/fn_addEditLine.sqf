#include "..\script_component.hpp"

/*
* Author: Zorn
* Adds a line for the whole rack to the window of the Zeus module, for addons that keep more about a rack. On every machine, in preInit.
*
* Arguments:
* 0: Key, not one of acrex_racks_fnc_getEditLines <STRING>
* 1: Called on the machine of Zeus with [object]: [label, options [[value, text], ...], current value], [] for no line <CODE>
* 2: Called on the server with [object, new value] <CODE>
*
* Return Value:
* None
*
* Example:
* ["relayForwarding", { _this call my_fnc_get }, { _this call my_fnc_set }] call acrex_racks_fnc_addEditLine
*
* Public: Yes
*/

params [["_key", "", [""]], ["_get", {}, [{}]], ["_set", {}, [{}]]];

GVAR(editLines) set [_key, [_get, _set]];
