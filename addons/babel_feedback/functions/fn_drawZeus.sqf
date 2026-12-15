#include "..\script_component.hpp"

/*
* Author: Zorn
* Draw3D handler: while the Zeus interface is open, draws a tag with the current language next to every player,
* see FUNC(getZeusIcons).
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* addMissionEventHandler ["Draw3D", { call acrex_babel_feedback_fnc_drawZeus }];
*
* Public: No
*/

if (isNull (findDisplay ZEUS_DISPLAY) || { !SET(zeusView) }) exitWith {};

{ drawIcon3D (_x select 2) } forEach ([allPlayers] call FUNC(getZeusIcons));
