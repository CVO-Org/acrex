#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the external antennas a Radio Station Rack can be connected to, nearest first: in reach, free, and made for every radio
* that is in it. An empty rack fits all.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* Antennas <ARRAY of OBJECT>
*
* Example:
* [_box] call acrex_racks_fnc_findAntennas
*
* Public: No
*/

params [["_object", objNull, [objNull]]];

if (isNull _object) exitWith { [] };

private _classes = ("true" configClasses (configFile >> QGVAR(antennas))) apply { configName _x };
private _radios = ([_object] call FUNC(getRadios)) - [""];

// nearestObjects sorts by distance
(nearestObjects [_object, _classes, [_object] call FUNC(getReach)]) select {
    private _antenna = _x;
    [_antenna] call FUNC(isAntennaFree) && { _radios findIf { !([_x, _antenna] call FUNC(canUseAntenna)) } == -1 }
}
