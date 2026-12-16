#include "..\script_component.hpp"

/*
* Author: Zorn
* Moves a part of a housing at once, e.g. hides it. Only for parts with animPeriod 0.
* The functions that use it run on every machine, but only one of them moves the part, the server: the effect of animate is
* global. A local object is moved by its own machine.
* A player kilometres away (seen at 4 km and more) still has the old phase, and gets the new one when coming near (server round of
* 2026-12-16): don't read it there.
* In 3DEN nothing is simulated, only an instant animateSource moves anything there.
*
* Arguments:
* 0: Housing <OBJECT>
* 1: Part: the name of its animation in the model, which is also the name of its animation source <STRING>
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

params ["_housing", "_part", "_phase"];

if (!isServer && { !local _housing }) exitWith {};

if (is3DEN) exitWith { _housing animateSource [_part, _phase, true] };
_housing animate [_part, _phase, true];
