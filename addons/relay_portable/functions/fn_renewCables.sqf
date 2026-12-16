#include "..\script_component.hpp"

/*
* Author: Zorn
* Lays the cables of all connected relay cases again. Server only, called when a player has joined.
* A machine builds the rope of a cable that is already there with its start attached to the case, and then the game doesn't
* move the rope (acrex_relay_portable_fnc_createCable): for a late joiner it hung straight down, its other end metres away
* from the ground spike. A cable laid while the player is in the game is right for everybody.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] call acrex_relay_portable_fnc_renewCables
*
* Public: No
*/

if (!isServer) exitWith {};

{
    (_x getVariable [QGVAR(cable), []]) params ["", "", "", ["_gsa", objNull]];
    // carried, or a mast change is going on: its cable is laid again afterwards anyway
    if (isNull _gsa || { !isNull attachedTo _x } || { _x getVariable [QGVAR(mastChange), false] }) then { continue };
    [_x, _gsa] call FUNC(createCable);
} forEach (GVAR(cases) select { !isNull _x });
