#include "..\script_component.hpp"

/*
* Author: Zorn
* Children of the case action "Connect to ground spike": one per free ground spike in reach, nearest first,
* named by type and distance ("Ground spike with mast (4 m)").
*
* Arguments:
* 0: Relay case <OBJECT>
*
* Return Value:
* ACE child actions <ARRAY>
*
* Example:
* [_case] call acrex_relay_portable_fnc_connectChildren
*
* Public: No
*/

params [["_case", objNull, [objNull]]];

private _radio = ([_case] call FUNC(getCaseRadio)) param [0, ""];

private _children = [];
{
    private _type = localize ([LSTRING(groundSpike), LSTRING(groundSpikeMast)] select (_x isKindOf "vhf30108Item"));
    private _action = [
        format ["%1_%2", QGVAR(connectTo), _forEachIndex],
        format ["%1 (%2 m)", _type, round (_case distance _x)],
        "\idi\acre\addons\ace_interact\data\icons\antenna.paa",
        {
            params ["_case", "", "_gsa"];
            [ QGVAR(connect), [_case, _gsa, acre_player] ] call CBA_fnc_serverEvent;
        },
        { true },
        {},
        _x
    ] call ace_interact_menu_fnc_createAction;
    _children pushBack [_action, [], _case];
} forEach ([_case, _radio, true] call FUNC(findGroundSpike));

_children
