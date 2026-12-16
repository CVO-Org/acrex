#include "..\script_component.hpp"

/*
* Author: Zorn
* Where a radio is laid down at a Radio Station Rack: in front of it, at the height of its foot.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* Position ASL <ARRAY>
*
* Example:
* [_box] call acrex_racks_fnc_getGroundPos
*
* Public: No
*/

params ["_object"];

(0 boundingBoxReal _object) params ["_min", "_max"];
private _pos = _object modelToWorldWorld [((_min select 0) + (_max select 0)) / 2, (_min select 1) - 0.3, 0];
_pos set [2, (_object modelToWorldWorld [0, 0, _min select 2]) select 2];

_pos
