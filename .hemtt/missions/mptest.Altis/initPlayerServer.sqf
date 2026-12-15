// MP test, server: a player's unit is ready - log the join, give the Zeus slots their game master.
params ["_player", "_didJIP"];

["E01", "INFO", format ["player joined | %1 in slot '%2' (%3), JIP %4", name _player, vehicleVarName _player, side group _player, _didJIP]] call mptest_fnc_log;
[_player] call mptest_fnc_assignZeus;
