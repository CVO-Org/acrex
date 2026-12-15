#include "..\script_component.hpp"

/*
* Author: Zorn
* Takes over a ground spike connection ACRE2 made for the radio of a relay case (server): after a mast change ACRE2
* connects the radio again itself (sys_gsa fnc_handleMast), with its check and cable for the radio's "object", which
* for a radio a player mounted is still that player. Removes that check and cable and lays the case's own cable;
* from then on acrex_relay_portable_fnc_checkCases keeps the connection.
* Also the server handler of ACRE2's event acre_sys_gsa_connectGsa: runs right after ACRE2's own handler.
*
* Arguments:
* 0: Ground spike <OBJECT>
* 1: Radio ID <STRING>
*
* Return Value:
* Taken over <BOOL>
*
* Example:
* [_gsa, _radio] call acrex_relay_portable_fnc_adoptConnection
*
* Public: No
*/

params [["_gsa", objNull, [objNull]], ["_radio", "", [""]]];

if (!isServer || { isNull _gsa } || { _radio isEqualTo "" }) exitWith { false };

private _case = GVAR(cases) select { !isNull _x && { _radio in ([_x] call FUNC(getCaseRadio)) } } param [0, objNull];
if (isNull _case) exitWith { false };

// ACRE2 refused (e.g. the radio was still connected): nothing to take over
if (([_case, _radio] call FUNC(getCaseGroundSpike)) isNotEqualTo _gsa) exitWith { false };

[_radio] call FUNC(removeAcreCheck);
_case setVariable [QGVAR(connectedRadio), _radio, true];
[_case, _gsa] call FUNC(createCable);
[ QGVAR(dropAcreCable), [_gsa] ] call CBA_fnc_globalEvent;

true
