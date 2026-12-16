#include "..\script_component.hpp"

/*
* Author: Zorn
* Gives a radio its own antenna back, on the server, whatever has happened to the external one meanwhile. As ACRE2's sys_gsa
* fnc_disconnectServer (2.14), without what it does for the player who carries the radio.
*
* Arguments:
* 0: Radio ID <STRING>
*
* Return Value:
* None
*
* Example:
* ["acre_prc152_id_1"] call acrex_racks_fnc_detachAntenna
*
* Public: No
*/

params ["_radio"];

// deleted with its rack: nothing to give back
if !([_radio] call acre_sys_data_fnc_isRadioInitialized) exitWith {};

private _own = [_radio] call FUNC(getOwnAntenna);
if (_own isNotEqualTo "") then { [_radio, 0, _own, call acre_main_fnc_fastHashCreate, true] call acre_sys_components_fnc_attachSimpleComponent };
[_radio, "setState", ["externalAntennaConnected", [false, objNull]]] call acre_sys_data_fnc_dataEvent;
