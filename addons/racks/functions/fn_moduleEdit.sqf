#include "..\script_component.hpp"

/*
* Author: Zorn
* Zeus module "Edit Radio Station Rack": opens the window for the rack it was dropped on, or for the nearest one within 3 m. Runs on every
* machine, works on the one of the Zeus who has placed it. The module goes at once.
*
* Arguments:
* 0: Module <OBJECT>
* 1: Synchronized units <ARRAY> (not used)
* 2: Activated <BOOL>
*
* Return Value:
* None
*
* Example:
* [_logic, [], true] call acrex_racks_fnc_moduleEdit
*
* Public: No
*/

params ["_logic", "", ["_activated", true]];

if (!_activated || { !local _logic }) exitWith {};

private _object = attachedTo _logic;
if !([_object] call FUNC(isRack)) then {
    // nearestObjects sorts by distance
    _object = ((nearestObjects [_logic, [], EDIT_DISTANCE]) select { [_x] call FUNC(isRack) && { alive _x } }) param [0, objNull];
};
deleteVehicle _logic;

if (!alive _object) exitWith { [[LSTRING(edit_noRack)]] call FUNC(showEditMessage) };

// next frame: the Zeus interface is still busy with placing the module
[{ _this call FUNC(openEdit) }, [_object]] call CBA_fnc_execNextFrame;
