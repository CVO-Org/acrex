// Singleplayer test: the state of the player tasks. The scenes are built on demand (mptest_fnc_setup).
// free area for the scenes, away from the units of mission.sqm
mptest_scenePos = [200, 200, 0];
mptest_scene = "";
mptest_speakers = [];
mptest_sceneObjects = [];

// the ruin of a destroyed tower is an object of its own: it belongs to the scene, so the next one starts clean
addMissionEventHandler ["BuildingChanged", {
    params ["_from", "_to"];
    if ( _from in mptest_sceneObjects ) then { mptest_sceneObjects pushBack _to };
}];

// result of the last "Check relay": true = the relay works
["acrex_relay_checked", {
    params ["", "_findings"];
    mptest_relayCheck = (_findings select -1) select 0;
}] call CBA_fnc_addEventHandler;

[] spawn mptest_fnc_taskServer;
