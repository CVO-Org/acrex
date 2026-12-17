#include "..\script_component.hpp"

/*
* Author: Zorn
* A radio was mounted: ACRE2 calls this in place of its own function (CfgAcreComponents.hpp). In a Radio Station Rack the radio is
* only connected and stays on its battery, so it gets none of the rack's extra power. Everywhere else ACRE2's own function runs.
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
* ["acre_vrc110_id_1", "mountRadio", "acre_prc152_id_1"] call acre_sys_data_fnc_dataEvent
*
* Public: No
*/

params ["_rack", "", "_radio"];

private _object = [_rack] call acre_sys_rack_fnc_getVehicleFromRack;

if !([_object] call FUNC(isRack)) exitWith {
    // e.g. acre_sys_rack_fnc_vrc110MountRadio; a rack of another mod can be based on one of ACRE2's
    private _config = configFile >> "CfgAcreComponents" >> ([_rack] call acre_sys_rack_fnc_getRackBaseClassname);
    private _function = {};
    while { isClass _config && { _function isEqualTo {} } } do {
        _function = missionNamespace getVariable [format ["acre_sys_rack_fnc_%1MountRadio", (toLower configName _config) select [5]], {}];
        _config = inheritsFrom _config;
    };
    _this call _function;
};

private _config = configFile >> QGVAR(radios) >> ([_radio] call FUNC(getRadioClass));
[_rack, getNumber (_config >> "rackConnector"), _radio, getNumber (_config >> "radioConnector"), call acre_main_fnc_fastHashCreate, false] call acre_sys_components_fnc_attachComplexComponent;
