#include "..\script_component.hpp"

/*
* Author: Zorn
* Children of the action "Radios" of a Radio Station Rack. An empty slot offers the unit's radios that fit, a slot with a radio
* has ACRE2's own actions for it (sys_rack fnc_rackChildrenActions), except that "Unmount" asks the server: ACRE2 takes the
* radio out on the player's machine without asking, and two players at the same moment both got one. With more than one slot
* each has its own entry.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Unit <OBJECT>
*
* Return Value:
* ACE child actions <ARRAY>
*
* Example:
* [_box, player] call acrex_racks_fnc_rackActions
*
* Public: No
*/

params ["_object", "_unit"];

if !([_object, _unit] call FUNC(canReach)) exitWith { [] };

private _rename = [
    QGVAR(rename),
    format ["%1: %2", localize LSTRING(name), [_object] call FUNC(getName)],
    "",
    { [_this select 0] call FUNC(rename) },
    { true }
] call ace_interact_menu_fnc_createAction;

private _slots = _object getVariable [QGVAR(slots), []];
if (count _slots == 1) exitWith { ([_object, _unit, 0] call FUNC(slotActions)) + [[_rename, [], _object]] };

private _actions = [];
{
    private _action = [
        format [QGVAR(slot_%1), _forEachIndex],
        format [localize LSTRING(slot), _forEachIndex + 1],
        "\idi\acre\addons\ace_interact\data\icons\rack.paa",
        {},
        { true },
        { _this call FUNC(slotActions) },
        _forEachIndex
    ] call ace_interact_menu_fnc_createAction;
    _actions pushBack [_action, [], _object];
} forEach _slots;

_actions pushBack [_rename, [], _object];
_actions
