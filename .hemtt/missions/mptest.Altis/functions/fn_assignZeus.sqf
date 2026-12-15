/*
* Author: Zorn
* Gives a unit the mission's Zeus (game master) - the slots zeus_1 / zeus_2, and the player in singleplayer.
* Server only. Called when the player's unit is ready (initPlayerServer.sqf) and after each respawn.
* Creates the curator module on first use, with all loaded addons (the relay objects included).
*
* Arguments:
* 0: Unit <OBJECT>
*
* Return Value:
* None
*
* Example:
* [player] remoteExecCall ["mptest_fnc_assignZeus", 2];
*
* Public: No
*/

params [ ["_unit", objNull, [objNull]] ];

if ( !isServer || { isNull _unit } ) exitWith {};
if ( isMultiplayer && { !(vehicleVarName _unit in ["zeus_1", "zeus_2"]) } ) exitWith {};

private _curator = missionNamespace getVariable ["mptest_curator_" + vehicleVarName _unit, objNull];
if ( isNull _curator ) then {
    _curator = (createGroup sideLogic) createUnit ["ModuleCurator_F", [0, 0, 0], [], 0, "NONE"];
    _curator setVariable ["Addons", 3, true];
    _curator setVariable ["Forced", 0, true];
    _curator setVariable ["Name", "MP-Test", true];
    _curator addCuratorAddons activatedAddons;
    missionNamespace setVariable ["mptest_curator_" + vehicleVarName _unit, _curator, true];
};

// the relays, the station and every unit can be edited
_curator addCuratorEditableObjects [
    allUnits + (allMissionObjects "acrex_relay_medium") + (allMissionObjects "acrex_relay_large") + [missionNamespace getVariable ["mptest_station", objNull]] - [objNull],
    true
];

if ( getAssignedCuratorUnit _curator isEqualTo _unit ) exitWith {};

unassignCurator _curator;
[{
    params ["_unit", "_curator"];
    _unit assignCurator _curator;
    ["R06", "INFO", format ["zeus | %1 (%2) is game master", name _unit, vehicleVarName _unit]] call mptest_fnc_log;
}, [_unit, _curator], 1] call CBA_fnc_waitAndExecute;
