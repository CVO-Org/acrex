#include "..\script_component.hpp"

/*
* Author: Zorn
* Takes the radio out of an ACRE2 rack on the server, as ACRE2's sys_rack fnc_unmountRadio but without a player. The radio
* isn't anywhere afterwards: the caller has to give it to somebody or lay it down.
*
* Arguments:
* 0: Rack ID <STRING>
* 1: ID of the radio in it <STRING>
*
* Return Value:
* None
*
* Example:
* ["acre_vrc110_id_1", "acre_prc152_id_1"] call acrex_racks_fnc_emptyRack
*
* Public: No
*/

params ["_rack", "_radio"];

// first of all: nobody may still use it when the rack is empty
if ("_id_" in toLower _radio) then { [QGVAR(endUse), [[_rack] call acre_sys_rack_fnc_getVehicleFromRack, _radio]] call CBA_fnc_globalEvent };

[_rack, "setState", ["mountedRadio", ""]] call acre_sys_data_fnc_dataEvent;

// only a class: ACRE2 hasn't given the new radio an ID yet and knows nothing about it
if !("_id_" in toLower _radio) exitWith {};

[_rack, _radio] call acre_sys_components_fnc_detachAllConnectorsFromComponent;
[_rack, "unmountRadio", _radio] call acre_sys_data_fnc_dataEvent;
