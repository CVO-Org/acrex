#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the mount of the case's model for a kind of radio (config acrex_housings_radios).
*
* Arguments:
* 0: Radio class <STRING>
*
* Return Value:
* Name of the mount, "" without a radio <STRING>
*
* Example:
* ["ACRE_PRC152"] call acrex_relay_portable_fnc_getMount // "prc152"
*
* Public: No
*/

params ["_class"];

if (_class isEqualTo "") exitWith { "" };

private _mounts = "true" configClasses (configFile >> QEGVAR(housings,radios));
configName (_mounts param [_mounts findIf { getText (_x >> "item") == _class }, configNull])
