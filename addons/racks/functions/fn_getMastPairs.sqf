#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the antennas around a place that the antenna there could become when its mast is put on or taken off.
*
* Arguments:
* 0: Antenna, or what is known of it: [class, position ASL] <OBJECT or ARRAY>
*
* Return Value:
* Antennas, nearest first <ARRAY of OBJECT>
*
* Example:
* [_groundSpike] call acrex_racks_fnc_getMastPairs
*
* Public: No
*/

params ["_antenna"];

private _place = if (_antenna isEqualType objNull) then { [typeOf _antenna, getPosASL _antenna] } else { _antenna };
_place params ["_class", "_pos"];

private _pair = getText (configFile >> QGVAR(antennas) >> _class >> "mastPair");
if (_pair isEqualTo "") exitWith { [] };
(nearestObjects [ASLToAGL _pos, [_pair], MAST_CHANGE_DISTANCE]) select { typeOf _x == _pair }
