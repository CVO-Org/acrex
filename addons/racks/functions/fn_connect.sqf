#include "..\script_component.hpp"

/*
* Author: Zorn
* Action of a housing "Connect to antenna": connects it to the nearest free external antenna (on the server).
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_object] call acrex_racks_fnc_connect
*
* Public: No
*/

params [["_object", objNull, [objNull]]];

private _antennas = [_object] call FUNC(findAntennas);
if (_antennas isEqualTo []) exitWith {};

[QGVAR(connect), [_object, _antennas select 0, acre_player]] call CBA_fnc_serverEvent;
