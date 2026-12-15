#include "..\script_component.hpp"

/*
* Author: Zorn
* Case action "Connect to ground spike": connects the case's radio to the nearest free ground spike (on the server).
*
* Arguments:
* 0: Relay case <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_case] call acrex_relay_portable_fnc_connect
*
* Public: No
*/

params [["_case", objNull, [objNull]]];

private _radio = ([_case] call FUNC(getCaseRadio)) param [0, ""];
private _gsa = [_case, _radio] call FUNC(findGroundSpike);
if (isNull _gsa) exitWith {};

[ QGVAR(connect), [_case, _gsa, acre_player] ] call CBA_fnc_serverEvent;
