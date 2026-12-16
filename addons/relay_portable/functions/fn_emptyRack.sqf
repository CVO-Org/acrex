#include "..\script_component.hpp"

/*
* Author: Zorn
* Empties a rack of a relay case on the server, as ACRE2's sys_rack fnc_unmountRadio but without a player. The radio isn't
* anywhere afterwards: the caller has to give it to somebody or lay it down.
*
* Arguments:
* 0: Rack ID <STRING>
* 1: ID of the radio in it <STRING>
*
* Return Value:
* None
*
* Example:
* ["acre_vrc110_id_1", "acre_prc152_id_1"] call acrex_relay_portable_fnc_emptyRack
*
* Public: No
*/

params ["_rack", "_radio"];

[_rack, "setState", ["mountedRadio", ""]] call acre_sys_data_fnc_dataEvent;
[_rack, _radio] call acre_sys_components_fnc_detachAllConnectorsFromComponent;
[_rack, "unmountRadio", _radio] call acre_sys_data_fnc_dataEvent;
