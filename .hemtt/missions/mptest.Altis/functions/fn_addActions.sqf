/*
* Author: Zorn
* The player's test actions (client, once):
* - ACE self-interaction "MP-Test": checklist, checks, teleports, radios, die (to test respawn),
* - ACE interaction on the relay towers: destroy and repair (tests R05 / R06), only from this mission,
* - without ACE: the same main entries as scroll-wheel actions (they are lost on respawn - initPlayerLocal and
*   onPlayerRespawn add them again).
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call mptest_fnc_addActions;
*
* Public: No
*/

if !( hasInterface ) exitWith {};

if !( isClass (configFile >> "CfgPatches" >> "ace_interact_menu") ) exitWith {
    player addAction [localize "STR_mptest_ui_openChecklist", { call mptest_fnc_openChecklist }, nil, 0, false];
    player addAction [localize "STR_mptest_ui_checks", { ["demand"] spawn mptest_fnc_runChecks }, nil, 0, false];
};

if !( isNil "mptest_actionsAdded" ) exitWith {};
mptest_actionsAdded = true;

private _root = ["mptest_root", "MP-Test", "", {}, { true }] call ace_interact_menu_fnc_createAction;
["CAManBase", 1, ["ACE_SelfActions"], _root, true] call ace_interact_menu_fnc_addActionToClass;

{
    _x params ["_name", "_label", "_statement"];
    private _action = [_name, _label, "", _statement, { true }] call ace_interact_menu_fnc_createAction;
    ["CAManBase", 1, ["ACE_SelfActions", "mptest_root"], _action, true] call ace_interact_menu_fnc_addActionToClass;
} forEach [
    ["mptest_checklist", localize "STR_mptest_ui_openChecklist", { call mptest_fnc_openChecklist }],
    ["mptest_checks",    localize "STR_mptest_ui_checks", { ["demand"] spawn mptest_fnc_runChecks }],
    ["mptest_checksAll", localize "STR_mptest_ui_checksAll", { ["demand-all"] remoteExec ["mptest_fnc_runChecks", 0] }],
    ["mptest_radios",    localize "STR_mptest_ui_radios", { call mptest_fnc_loadout }],
    ["mptest_die",       localize "STR_mptest_ui_die", { player setDamage 1 }]
];

// teleports: one child per published test position
private _teleport = ["mptest_teleport", "Teleport", "", {}, { true }, {
    (missionNamespace getVariable ["mptest_points", []]) apply {
        _x params ["_key"];
        [[
            "mptest_tp_" + _key, localize format ["STR_mptest_go_%1", _key], "",
            { (_this select 2) call mptest_fnc_teleport },
            { true }, {}, [_key]
        ] call ace_interact_menu_fnc_createAction, [], _target]
    }
}] call ace_interact_menu_fnc_createAction;
["CAManBase", 1, ["ACE_SelfActions", "mptest_root"], _teleport, true] call ace_interact_menu_fnc_addActionToClass;

// on the towers: destroy and repair, to test the terminal removal and a repair (Zeus can do the same)
{
    private _class = _x;
    {
        _x params ["_name", "_label", "_statement", "_condition"];
        private _action = [_name, _label, "", _statement, _condition] call ace_interact_menu_fnc_createAction;
        [_class, 0, ["ACE_MainActions"], _action] call ace_interact_menu_fnc_addActionToClass;
    } forEach [
        ["mptest_destroy", localize "STR_mptest_ui_destroy", { _target setDamage 1; ["R05", "INFO", format ["tower destroyed by %1 | %2", name _player, typeOf _target]] call mptest_fnc_log }, { alive _target }],
        ["mptest_repair",  localize "STR_mptest_ui_repair", { _target setDamage 0; ["R06", "INFO", format ["tower repaired by %1 | %2", name _player, typeOf _target]] call mptest_fnc_log }, { !alive _target }]
    ];
} forEach ["acrex_relay_medium", "acrex_relay_large"];
