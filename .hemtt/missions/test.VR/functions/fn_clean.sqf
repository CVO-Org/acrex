/*
* Author: Zorn
* Removes the current scene: speakers, their speech and everything else a scene has put into mptest_sceneObjects.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call mptest_fnc_clean;
*
* Public: No
*/

mptest_scene = "";

{
    ["acre_remoteStoppedSpeaking", [_x]] call CBA_fnc_localEvent;
    deleteVehicle _x;
} forEach mptest_speakers;
mptest_speakers = [];

{ deleteVehicle _x } forEach mptest_sceneObjects;
mptest_sceneObjects = [];

// a collapsed tower leaves a crater
{ deleteVehicle _x } forEach (mptest_scenePos nearObjects ["#crater", 100]);

player removeAction (missionNamespace getVariable ["mptest_wallAction", -1]);
hintSilent "";
