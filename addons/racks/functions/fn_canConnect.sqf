#include "..\script_component.hpp"

/*
* Author: Zorn
* Condition of the action "Connect to antenna": no external antenna yet, and a free one in reach. With or without a radio.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* Can connect <BOOL>
*
* Example:
* [_object] call acrex_racks_fnc_canConnect
*
* Public: No
*/

params [["_object", objNull, [objNull]]];

alive _object && { isNull ([_object] call FUNC(getExternalAntenna)) } && { ([_object] call FUNC(findAntennas)) isNotEqualTo [] }
