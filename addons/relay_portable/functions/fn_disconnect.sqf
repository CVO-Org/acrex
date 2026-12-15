#include "..\script_component.hpp"

/*
* Author: Zorn
* Case action "Disconnect ground spike".
*
* Arguments:
* 0: Relay case <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_case] call acrex_relay_portable_fnc_disconnect
*
* Public: No
*/

params [["_case", objNull, [objNull]]];

[ QGVAR(disconnect), [_case] ] call CBA_fnc_serverEvent;
