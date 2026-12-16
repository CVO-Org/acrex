#include "..\script_component.hpp"

/*
* Author: Zorn
* Condition of the action "Connect to ground spike": a radio is mounted, it has no ground spike yet and a free
* one is in reach.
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

if !(alive _object) exitWith { false };

private _radio = [_object] call FUNC(getConnectRadio);
_radio isNotEqualTo ""
&& { isNull ([_object, _radio] call FUNC(getGroundSpike)) }
&& { !isNull ([_object, _radio] call FUNC(findGroundSpike)) }
