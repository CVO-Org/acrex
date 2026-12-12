#include "..\script_component.hpp"

/*
* Author: Zorn
* Handles ACRE's "acre_remoteStoppedSpeaking" event: keeps the icon for the linger time, then FUNC(draw) drops the unit.
*
* Arguments:
* 0: Unit that stopped speaking <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_unit] call acrex_babel_feedback_fnc_onRemoteStoppedSpeaking;
*
* Public: No
*/

params [ ["_unit", objNull, [objNull]] ];

if !(_unit in GVAR(speakers)) exitWith {};

_unit setVariable [QGVAR(speakingUntil), CBA_missionTime + SET(lingerTime)];
