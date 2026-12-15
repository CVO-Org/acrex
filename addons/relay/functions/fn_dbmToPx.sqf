#include "..\script_component.hpp"

/*
* Author: Zorn
* Converts a signal in dBm to ACRE2's signal quality (0..1) for a receiving radio, the same way ACRE2 does
* (sys_signal fnc_handleSignalReturn).
*
* Arguments:
* 0: Signal in dBm <NUMBER>
* 1: Receiving radio ID <STRING>
*
* Return Value:
* Signal quality 0..1 <NUMBER>
*
* Example:
* [-80, "acre_prc152_id_1"] call acrex_relay_fnc_dbmToPx
*
* Public: No
*/

params ["_dBm", "_radioId"];

if (_dBm < SIGNAL_MIN_VALID) exitWith { 0 };

([_radioId] call FUNC(getSensitivity)) params ["_min", "_max"];
if (_max isEqualTo _min) exitWith { 0 };

(((_dBm - _min) / (_max - _min)) max 0) min 1
