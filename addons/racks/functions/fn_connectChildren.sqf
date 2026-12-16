#include "..\script_component.hpp"

/*
* Author: Zorn
* Children of the action "Connect to ground spike": one per free ground spike in reach, nearest first,
* named by type and distance ("Ground spike with mast (4 m)").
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

private _radio = [_object] call FUNC(getConnectRadio);

private _children = [];
{
    private _type = localize ([LSTRING(groundSpike), LSTRING(groundSpikeMast)] select (_x isKindOf "vhf30108Item"));
    private _action = [
        format ["%1_%2", QGVAR(connectTo), _forEachIndex],
        format ["%1 (%2 m)", _type, round (_object distance _x)],
        "\idi\acre\addons\ace_interact\data\icons\antenna.paa",
        {
            params ["_object", "", "_gsa"];
            [ QGVAR(connect), [_object, _gsa, acre_player] ] call CBA_fnc_serverEvent;
        },
        { true },
        {},
        _x
    ] call ace_interact_menu_fnc_createAction;
    _children pushBack [_action, [], _object];
} forEach ([_object, _radio, true] call FUNC(findGroundSpike));

_children
