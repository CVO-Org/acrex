#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the ACRE2 ground spike antenna a radio is connected to.
* ACRE2 keeps the connection in the radio's state "externalAntennaConnected" ([connected, ground spike]), which every
* machine knows (sys_gsa fnc_getConnectedGsa).
*
* Arguments:
* 0: Radio ID <STRING>
*
* Return Value:
* Ground spike, objNull without a connected ground spike or when it is destroyed <OBJECT>
*
* Example:
* ["acre_prc117f_id_1"] call acrex_relay_fnc_getRadioGroundSpike
*
* Public: No
*/

params ["_radio"];

// nil for a radio ACRE2 no longer knows
private _state = [_radio, "getState", "externalAntennaConnected"] call acre_sys_data_fnc_dataEvent;
if (isNil "_state" || { !(_state isEqualType []) }) exitWith { objNull };

_state params [["_connected", false, [false]], ["_gsa", objNull, [objNull]]];
if (!_connected || { !alive _gsa }) exitWith { objNull };

_gsa
