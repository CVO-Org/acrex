#include "..\script_component.hpp"

/*
* Author: Zorn
* Size, mounting, colour, wear and visible radios of a cabinet on this machine: the housings' functions only have a local effect.
*
* Arguments:
* 0: Cabinet <OBJECT>
* 1: Colour <STRING>
* 2: Wear <STRING>
* 3: Radios from the lowest shelf up <ARRAY>
* 4: Racks <NUMBER>
* 5: Mounting <STRING>
*
* Return Value:
* None
*
* Example:
* [_cabinet, "olive", "light", ["prc117f", "", ""], 3, "ground"] call acrex_relay_towers_fnc_dressCabinet
*
* Public: No
*/

params ["_cabinet", "_colour", "_wear", "_radios", "_racks", "_mounting"];

if (isNull _cabinet) exitWith {};

// on the server too: the parts are also in the geometry
[_cabinet, _racks] call EFUNC(housings,setRacks);
[_cabinet, _mounting] call EFUNC(housings,setMounting);

if (!hasInterface) exitWith {};

[_cabinet, _colour, _wear] call EFUNC(housings,setLook);
{ [_cabinet, _forEachIndex + 1, _x] call EFUNC(housings,setRadio) } forEach _radios;
