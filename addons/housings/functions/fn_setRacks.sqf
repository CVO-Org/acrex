#include "..\script_component.hpp"

/*
* Author: Zorn
* Sets the size of a radio cabinet: the number of racks it has room for. It grows upwards, the racks it already has stay
* where they are. Radios in slots above the new size are hidden and come back when the cabinet gets bigger again.
* Called on the server, every player sees it, also those who join later (acrex_housings_fnc_share); elsewhere the effect is local.
*
* Arguments:
* 0: Cabinet <OBJECT>
* 1: Racks, 1 to 5 <NUMBER>
*
* Return Value:
* Racks set, 0 if the object is no cabinet <NUMBER>
*
* Example:
* [cursorObject, 5] call acrex_housings_fnc_setRacks
*
* Public: Yes
*/

params [["_housing", objNull, [objNull]], ["_racks", 3, [0]]];

if (isNull _housing || { getNumber (configOf _housing >> QGVAR(racks)) == 0 }) exitWith { 0 };

_racks = 1 max (round _racks) min 5;
_housing setVariable [QGVAR(racks), _racks];

for "_i" from 1 to 5 do {
    [_housing, format ["size_%1", _i], parseNumber (_i != _racks)] call FUNC(animatePart);
    // its door has an animation of its own for the same source (in 3DEN the source moves both)
    if (!is3DEN) then { [_housing, format ["door_%1_hide", _i], parseNumber (_i != _racks)] call FUNC(animatePart) };
};
[_housing] call FUNC(setMounting);

private _radios = _housing getVariable [QGVAR(radios), createHashMap];
for "_i" from 1 to 5 do {
    [_housing, _i, _radios getOrDefault [_i, ""]] call FUNC(setRadio);
};
[_housing] call FUNC(share);

_racks
