#include "..\script_component.hpp"

/*
* Author: Zorn
* Checks whether a radio is switched on. False for a radio ACRE2 doesn't know (any more).
*
* Arguments:
* 0: Radio ID <STRING>
*
* Return Value:
* Switched on <BOOL>
*
* Example:
* ["acre_prc117f_id_1"] call acrex_relay_fnc_isRadioOn
*
* Public: No
*/

params ["_radioId"];

private _state = [_radioId, "getOnOffState"] call acre_sys_data_fnc_dataEvent;
!isNil "_state" && { _state isEqualTo 1 }
