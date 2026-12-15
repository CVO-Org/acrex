#include "..\script_component.hpp"

/*
* Author: Zorn
* Children of the self action "Deploy relay case": one per relay case the unit carries. Each one sets its case up
* in front of the unit after DEPLOY_TIME seconds (ACE progress bar); the server creates it (acrex_relay_portable_fnc_deployServer).
*
* Arguments:
* 0: Unit <OBJECT>
*
* Return Value:
* ACE child actions <ARRAY>
*
* Example:
* [player] call acrex_relay_portable_fnc_deploy
*
* Public: No
*/

params ["_unit"];

private _carried = (items _unit) arrayIntersect (items _unit);
_carried = _carried select { isText (configFile >> "CfgWeapons" >> _x >> QGVAR(deployed)) };

_carried apply {
    private _cfg = configFile >> "CfgWeapons" >> _x;
    private _action = [_x, getText (_cfg >> "displayName"), getText (_cfg >> "picture"), {
        params ["_target", "_unit", "_item"];
        [DEPLOY_TIME, [_unit, _item], {
            (_this select 0) params ["_unit", "_item"];
            if !([_unit, _item] call FUNC(canDeploy)) exitWith {};
            _unit removeItem _item;
            private _pos = AGLToASL (_unit getRelPos [1.2, 0]);
            _pos set [2, (getPosASL _unit) select 2];
            [ QGVAR(deploy), [_unit, getText (configFile >> "CfgWeapons" >> _item >> QGVAR(deployed)), _pos, getDir _unit] ] call CBA_fnc_serverEvent;
        }, {}, localize LSTRING(deployProgress), {
            (_this select 0) params ["_unit", "_item"];
            [_unit, _item] call FUNC(canDeploy)
        }] call ace_common_fnc_progressBar;
    }, { true }, {}, _x] call ace_interact_menu_fnc_createAction;
    [_action, [], _unit]
}
