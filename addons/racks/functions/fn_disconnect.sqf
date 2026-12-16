#include "..\script_component.hpp"

/*
* Author: Zorn
* Action of a housing "Disconnect ground spike".
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_object] call acrex_racks_fnc_disconnect
*
* Public: No
*/

params [["_object", objNull, [objNull]]];

[ QGVAR(disconnect), [_object] ] call CBA_fnc_serverEvent;
