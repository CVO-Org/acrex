#include "..\script_component.hpp"

/*
* Author: Zorn
* Moves a part of a housing at once, e.g. hides it. Only for animation sources with animPeriod 0.
* Twice on purpose: on the machine of a player who joined after the housing was set up, the game ignores an instant
* animateSource (found in the server round on 2026-12-16), the normal one works there. Without simulation, as in 3DEN, only the
* instant one moves anything.
*
* Arguments:
* 0: Housing <OBJECT>
* 1: Animation source <STRING>
* 2: Phase <NUMBER>
*
* Return Value:
* None
*
* Example:
* [cursorObject, "mount_1_empty", 1] call acrex_housings_fnc_animatePart
*
* Public: No
*/

params ["_housing", "_source", "_phase"];

_housing animateSource [_source, _phase, true];
_housing animateSource [_source, _phase];
