#include "..\script_component.hpp"

/*
* Author: Zorn
* Condition of the case action "Connect to ground spike": a radio is mounted, it has no ground spike yet and a free
* one is in reach.
*
* Arguments:
* 0: Relay case <OBJECT>
*
* Return Value:
* Can connect <BOOL>
*
* Example:
* [_case] call acrex_relay_portable_fnc_canConnect
*
* Public: No
*/

params [["_case", objNull, [objNull]]];

if !(alive _case) exitWith { false };

private _radio = ([_case] call FUNC(getCaseRadio)) param [0, ""];
_radio isNotEqualTo ""
&& { isNull ([_case, _radio] call FUNC(getCaseGroundSpike)) }
&& { !isNull ([_case, _radio] call FUNC(findGroundSpike)) }
