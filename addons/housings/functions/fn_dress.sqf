#include "..\script_component.hpp"

/*
* Author: Zorn
* Gives a housing the look the server has sent (acrex_housings_fnc_share), on the machines of the players.
*
* Arguments:
* 0: Housing <OBJECT>
* 1: Colour, "" when nobody has set one <STRING>
* 2: Wear, "" when nobody has set one <STRING>
* 3: Racks of a cabinet, 0 when nobody has set them <NUMBER>
* 4: Mounting of a cabinet, "" when nobody has set one <STRING>
*
* Return Value:
* None
*
* Example:
* [_housing, "olive", "light", 0, ""] call acrex_housings_fnc_dress
*
* Public: No
*/

params ["_housing", "_colour", "_wear", "_racks", "_mounting"];

if (isServer || { isNull _housing }) exitWith {};

if (_racks > 0) then { [_housing, _racks] call FUNC(setRacks) };
if (_mounting isNotEqualTo "") then { [_housing, _mounting] call FUNC(setMounting) };
if (_colour isNotEqualTo "" || { _wear isNotEqualTo "" }) then { [_housing, _colour, _wear] call FUNC(setLook) };
