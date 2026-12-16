#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the ground spike a radio is connected to, according to ACRE2 (state externalAntennaConnected: [connected, object]).
* Also a destroyed one.
*
* Arguments:
* 0: Radio ID <STRING>
*
* Return Value:
* Antenna, objNull without one <OBJECT>
*
* Example:
* ["acre_prc152_id_1"] call acrex_racks_fnc_getRadioAntenna
*
* Public: No
*/

params ["_radio"];

// asked first: ACRE2 logs a warning for every state of a radio it does not know
if !([_radio] call acre_sys_data_fnc_isRadioInitialized) exitWith { objNull };

private _state = [_radio, "getState", "externalAntennaConnected"] call acre_sys_data_fnc_dataEvent;
if (isNil "_state" || { !(_state isEqualType []) }) exitWith { objNull };

_state params [["_connected", false, [false]], ["_antenna", objNull, [objNull]]];
[objNull, _antenna] select _connected
