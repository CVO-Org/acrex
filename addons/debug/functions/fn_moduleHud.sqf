#include "..\script_component.hpp"

/*
* Author: Zorn
* 3DEN module "Radio HUD": on every player's screen, the reception of radio traffic between the players -
* who transmits, on which radio, how strong it arrives and over which path (direct or a relay).
* For multiplayer tests of the relay addon. Runs on every machine with an interface.
*
* Arguments:
* 0: Module logic <OBJECT>
* 1: Synchronized units <ARRAY> (unused)
* 2: Activated <BOOL>
*
* Return Value:
* None
*
* Example:
* [_logic, [], true] call acrex_debug_fnc_moduleHud
*
* Public: No
*/

params ["_logic", "", ["_activated", true]];
if (!_activated || { !hasInterface }) exitWith {};

[_logic] spawn {
    params ["_logic"];
    waitUntil { !isNull player && { !isNull findDisplay 46 } };
    [_logic getVariable ["Share", true], _logic getVariable ["Hold", 5]] call FUNC(hudInit);
};
