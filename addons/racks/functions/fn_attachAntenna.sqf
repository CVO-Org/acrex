#include "..\script_component.hpp"

/*
* Author: Zorn
* Gives a radio the external antenna instead of its own, on the server. ACRE2 counts the place of the ground spike then.
* As ACRE2's sys_gsa fnc_connectServer (2.14), without its check, message and cable, which go to the player who carries the radio.
* Puts the antenna on past ACRE2's check of plug and socket (sys_components fnc_attachSimpleComponent): the ground spike's TNC plug
* doesn't fit the AN/PRC-77 and SEM 70, and ACRE2 would leave them their own antenna, only at the place of the ground spike.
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
[_radio, 0] call acre_sys_components_fnc_detachComponent;
[_radio, "attachComponent", [_component, 0, 0, call acre_main_fnc_fastHashCreate]] call acre_sys_data_fnc_dataEvent;
[_radio, "setState", ["externalAntennaConnected", [true, _antenna]]] call acre_sys_data_fnc_dataEvent;
