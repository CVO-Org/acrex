#include "..\script_component.hpp"

/*
* Author: Zorn
* Whether nobody can answer for a unit any more: it is deleted, dead, or its player has left (then it is local to the server).
*
* Arguments:
* 0: Unit <OBJECT>
* 1: The unit was on another machine before <BOOL>
*
* Return Value:
* Gone <BOOL>
*
* Example:
* [_unit, true] call acrex_racks_fnc_isGone
*
* Public: No
*/

params ["_unit", "_remote"];

!alive _unit || { _remote && { local _unit } }
