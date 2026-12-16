#include "..\script_component.hpp"

/*
* Author: Zorn
* Action of a housing "Connect to ground spike": connects the housing's radio to the nearest free ground spike (on the server).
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

private _radio = [_object] call FUNC(getConnectRadio);
private _gsa = [_object, _radio] call FUNC(findGroundSpike);
if (isNull _gsa) exitWith {};

[ QGVAR(connect), [_object, _gsa, acre_player] ] call CBA_fnc_serverEvent;
