#include "..\script_component.hpp"

/*
* Author: Zorn
* A radio has left its rack: ACRE2 calls this on every machine, in place of its own function (CfgAcreComponents.hpp). In a Radio Station
* Rack the player of this machine stops using it, in case the server's message about that (acrex_racks_fnc_emptyRack) comes later than
* this. Then ACRE2's own function runs, for every object.
*
* Arguments:
* 0: Rack ID <STRING>
* 1: Event <STRING>
* 2: Radio ID <STRING>
* 3: Rack data of ACRE2 <LOCATION>
*
* Return Value:
* None
*
* Example:
* ["acre_vrc110_id_1", "unmountRadio", "acre_prc152_id_1"] call acre_sys_data_fnc_dataEvent
*
* Public: No
*/

params ["_rack", "", "_radio"];

private _object = [_rack] call acre_sys_rack_fnc_getVehicleFromRack;
if ([_object] call FUNC(isRack)) then { [_object, _radio] call FUNC(endUse) };

// e.g. acre_sys_rack_fnc_vrc110UnmountRadio; a rack of another mod can be based on one of ACRE2's
private _config = configFile >> "CfgAcreComponents" >> ([_rack] call acre_sys_rack_fnc_getRackBaseClassname);
private _function = {};
while { isClass _config && { _function isEqualTo {} } } do {
    _function = missionNamespace getVariable [format ["acre_sys_rack_fnc_%1UnmountRadio", (toLower configName _config) select [5]], {}];
    _config = inheritsFrom _config;
};
_this call _function;
