#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the ground spike connected to the radio of a Radio Station Rack.
* ACRE2 keeps the connection in the radio's state "externalAntennaConnected" ([connected, ground spike]).
*
* Arguments:
* 0: Object <OBJECT>
* 1: Radio ID <STRING> (default: the housing's first mounted radio)
*
* Return Value:
* Ground spike, objNull without one <OBJECT>
*
* Example:
* [_object] call acrex_racks_fnc_getGroundSpike
*
* Public: No
*/

params [["_object", objNull, [objNull]], ["_radio", "", [""]]];

if (_radio isEqualTo "") then { _radio = [_object] call FUNC(getConnectRadio); };
if (_radio isEqualTo "") exitWith { objNull };

// nil for a radio ACRE2 no longer knows
private _state = [_radio, "getState", "externalAntennaConnected"] call acre_sys_data_fnc_dataEvent;
if (isNil "_state" || { !(_state isEqualType []) }) exitWith { objNull };

_state params [["_connected", false, [false]], ["_gsa", objNull, [objNull]]];
[objNull, _gsa] select (_connected && { alive _gsa })
