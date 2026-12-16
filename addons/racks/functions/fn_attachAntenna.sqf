#include "..\script_component.hpp"

/*
* Author: Zorn
* Gives a radio the external antenna instead of its own, on the server. ACRE2 counts the place of the ground spike then.
* As ACRE2's sys_gsa fnc_connectServer (2.14), without its check, message and cable, which go to the player who carries the radio.
*
* Arguments:
* 0: Radio ID <STRING>
* 1: Antenna <OBJECT>
*
* Return Value:
* None
*
* Example:
* ["acre_prc152_id_1", _groundSpike] call acrex_racks_fnc_attachAntenna
*
* Public: No
*/

params ["_radio", "_antenna"];

private _component = getText (configFile >> QGVAR(antennas) >> typeOf _antenna >> "component");
[_radio, 0, _component, call acre_main_fnc_fastHashCreate, true] call acre_sys_components_fnc_attachSimpleComponent;
[_radio, "setState", ["externalAntennaConnected", [true, _antenna]]] call acre_sys_data_fnc_dataEvent;
