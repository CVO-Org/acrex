// Singleplayer test: where the player started (link "Back to the start"), and the player tasks.
params ["_player"];

mptest_startPos = [getPosATL _player, getDir _player];
[] spawn mptest_fnc_taskClient;
