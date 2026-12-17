#include "..\script_component.hpp"

/*
* Author: Zorn
* Children of the action "Connect to antenna": one per free external antenna in reach, nearest first,
* named by kind, distance and direction ("Ground spike with mast (4 m, NE)").
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* ACE child actions <ARRAY>
*
* Example:
* [_object] call acrex_racks_fnc_connectChildren
*
* Public: No
*/

params [["_object", objNull, [objNull]]];

private _children = [];
{
    private _type = getText (configFile >> QGVAR(antennas) >> typeOf _x >> "displayName");
    private _direction = (localize LSTRING(directions) splitString ",") select (round ((_object getDir _x) / 45) mod 8);
    private _action = [
        format ["%1_%2", QGVAR(connectTo), _forEachIndex],
        format ["%1 (%2 m, %3)", _type, round (_object distance _x), _direction],
        "\idi\acre\addons\ace_interact\data\icons\antenna.paa",
        {
            params ["_object", "", "_antenna"];
            [QGVAR(connect), [_object, _antenna, acre_player]] call CBA_fnc_serverEvent;
        },
        { true },
        {},
        _x
    ] call ace_interact_menu_fnc_createAction;
    _children pushBack [_action, [], _object];
} forEach ([_object] call FUNC(findAntennas));

_children
