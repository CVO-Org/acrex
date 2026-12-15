#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the ACRE2 ground spike antenna connected to the radio of a relay (the first of its radios).
* ACRE2 keeps the connection in the radio's state "externalAntennaConnected" ([connected, ground spike]), which every
* machine knows (sys_gsa fnc_getConnectedGsa).
*
* Arguments:
* 0: Relay <HASHMAP>
*
* Return Value:
* Ground spike, objNull without a radio or a connected ground spike <OBJECT>
*
* Example:
* [_relay] call acrex_relay_fnc_getRelayGroundSpike
*
* Public: No
*/

params ["_relay"];

private _radio = ([_relay] call FUNC(getRelayRadios)) param [0, ""];
if (_radio isEqualTo "") exitWith { objNull };

// nil for a radio ACRE2 no longer knows
private _state = [_radio, "getState", "externalAntennaConnected"] call acre_sys_data_fnc_dataEvent;
if (isNil "_state" || { !(_state isEqualType []) }) exitWith { objNull };

_state params [["_connected", false, [false]], ["_gsa", objNull, [objNull]]];
if (!_connected || { !alive _gsa }) exitWith { objNull };

_gsa
