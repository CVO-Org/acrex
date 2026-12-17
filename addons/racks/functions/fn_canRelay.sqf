#include "..\script_component.hpp"

/*
* Author: Zorn
* Whether a kind of radio can relay: entry canRelay in the config of the addon relay (acrex_relay_radios), the only place it stands.
* Without that addon none can.
*
* Arguments:
* 0: Radio ID or class <STRING>
*
* Return Value:
* Can relay <BOOL>
*
* Example:
* ["acre_prc152_id_1"] call acrex_racks_fnc_canRelay
*
* Public: No
*/

params ["_radio"];

private _class = [_radio] call FUNC(getRadioClass);
_class isNotEqualTo "" && { getNumber (configFile >> QEGVAR(relay,radios) >> _class >> "canRelay") == 1 }
