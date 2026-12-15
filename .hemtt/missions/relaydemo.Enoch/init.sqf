/*
* Relay demo (Livonia / Enoch): the coverage map module of the debug addon (mission.sqm) does the work - it places three
* relays on high and low points and measures from its position. Controls: map > Coverage map.
*
* Unattended run (tools\relaydemo.ps1 writes auto.txt "<grid> <range> [<x> <y>]" and deletes it afterwards):
* after the module's first map, measure once more with those values, write every square to the RPT
* (acrex_debug_fnc_coverageExport), end the mission; init3DEN.sqf then quits the game.
*/

// the player on the ground, whatever height mission.sqm gives
if (hasInterface) then { player setPosATL ((getPosATL player select [0, 2]) + [0]) };

if !(fileExists "auto.txt") exitWith {};

[] spawn {
    private _args = ((loadFile "auto.txt") splitString (" ," + toString [9, 10, 13])) apply { parseNumber _x };

    // the module's first map (it waits for the relays' radios)
    private _until = time + 120;
    waitUntil {
        sleep 1;
        time > _until || { !isNil "acrex_debug_initDone" && { !acrex_debug_busy } && { acrex_debug_results isNotEqualTo [] } }
    };
    if (time > _until) then { diag_log text "[relaydemo]error|no first map from the module within 120 s" };

    acrex_debug_cellSize = _args param [0, acrex_debug_cellSize];
    acrex_debug_radius = _args param [1, acrex_debug_radius];
    if (count _args >= 4) then { acrex_debug_txPos = ATLToASL [_args select 2, _args select 3, 0] };
    [] call acrex_debug_fnc_coverageMeasure;
    call acrex_debug_fnc_coverageExport;

    uiNamespace setVariable ["relaydemo_done", true];
    endMission "END1";
    uiSleep 10;
    forceEnd;
};
