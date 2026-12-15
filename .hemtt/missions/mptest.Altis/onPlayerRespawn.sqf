// MP test, every player after a respawn: radios and languages again, actions, diary, Zeus, check the radios (E02).
params ["_newUnit", "_oldUnit"];

mptest_respawned = true;
call mptest_fnc_loadout;
call mptest_fnc_addActions;
call mptest_fnc_diary;
[player] remoteExecCall ["mptest_fnc_assignZeus", 2];

["E02", "INFO", format ["respawn | %1 at %2", name player, (getPosATL player) apply { round _x }]] call mptest_fnc_log;
["respawn"] spawn mptest_fnc_runChecks;
