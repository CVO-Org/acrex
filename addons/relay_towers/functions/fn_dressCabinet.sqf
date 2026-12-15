#include "..\script_component.hpp"

/*
* Author: Zorn
* Colour, wear and visible radios of a cabinet on this machine: the housings' functions only have a local effect.
*
* Arguments:
* 0: Cabinet <OBJECT>
* 1: Colour <STRING>
* 2: Wear <STRING>
* 3: Radios from the lowest shelf up <ARRAY>
*
* Return Value:
* None
*
* Example:
* [_cabinet, "olive", "light", ["prc117f", "", ""]] call acrex_relay_towers_fnc_dressCabinet
*
* Public: No
*/

params ["_cabinet", "_colour", "_wear", "_radios"];

if (!hasInterface || { isNull _cabinet }) exitWith {};

[_cabinet, _colour, _wear] call EFUNC(housings,setLook);
{ [_cabinet, _forEachIndex + 1, _x] call EFUNC(housings,setRadio) } forEach _radios;
