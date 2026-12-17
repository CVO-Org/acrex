#include "..\script_component.hpp"

/*
* Author: Zorn
* Shows a radio in a slot of a housing by its ACRE2 class, on this machine: named in the config of housings that are Radio Station Racks
* (acrex_racks_showRadio). A rack that only takes one kind of radio always shows the mount of this radio, also while it is empty.
*
* Arguments:
* 0: Housing <OBJECT>
* 1: Slot, from 0 <NUMBER>
* 2: Radio class, "" for none <STRING>
*
* Return Value:
* None
*
* Example:
* [_station, 0, "ACRE_PRC152"] call acrex_housings_fnc_showRadioClass
*
* Public: No
*/

params ["_housing", "_slot", "_class"];

private _mounts = "true" configClasses (configFile >> QGVAR(radios));
private _fnc_mount = {
    private _wanted = _this;
    if (_wanted isEqualTo "") exitWith { "" };
    configName (_mounts param [_mounts findIf { getText (_x >> "item") == _wanted }, configNull])
};
[_housing, _slot + 1, _class call _fnc_mount] call FUNC(setRadio);

private _only = getArray (configOf _housing >> QEGVAR(racks,allowedRadios));
if (_class isEqualTo "" && { count _only == 1 }) then {
    [_housing, format ["mount_%1_empty", _slot + 1], 1] call FUNC(animatePart);
    [_housing, format ["mount_%1_%2", _slot + 1, (_only select 0) call _fnc_mount], 0] call FUNC(animatePart);
};
