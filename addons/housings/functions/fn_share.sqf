#include "..\script_component.hpp"

/*
* Author: Zorn
* Sends the look of a housing to all players, also to those who join later: colour, wear, size and mounting of a cabinet. In multiplayer the game
* runs the expressions of 3DEN attributes on the server only, and textures set there are seen by nobody else. Server only; once per frame
* and housing, however many attributes it has.
*
* Arguments:
* 0: Housing <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_housing] call acrex_housings_fnc_share
*
* Public: No
*/

params ["_housing"];

if (!isServer || { !isMultiplayer } || { _housing getVariable [QGVAR(sharing), false] }) exitWith {};
_housing setVariable [QGVAR(sharing), true];

[{
    params ["_housing"];
    if (isNull _housing) exitWith {};
    _housing setVariable [QGVAR(sharing), false];

    private _jipId = format [QGVAR(dress_%1), netId _housing];
    [QGVAR(dress), [
        _housing,
        _housing getVariable [QGVAR(colour), ""],
        _housing getVariable [QGVAR(wear), ""],
        _housing getVariable [QGVAR(racks), 0],
        _housing getVariable [QGVAR(mounting), ""]
    ], _jipId] call CBA_fnc_globalEventJIP;
    if !(_housing getVariable [QGVAR(shared), false]) then {
        _housing setVariable [QGVAR(shared), true];
        [_jipId, _housing] call CBA_fnc_removeGlobalEventJIP; // once the housing is gone
    };
}, [_housing]] call CBA_fnc_execNextFrame;
