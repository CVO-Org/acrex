/*
* Relay demo (Stratis): the coverage map module of the debug addon (mission.sqm) does the work - it places three
* relays on high and low points and measures from its position. Controls: map > Coverage map.
*
* Unattended run (tools\relaydemo.ps1 writes auto.txt "<grid> <range> [<x> <y>]" and deletes it afterwards):
* after the module's first map, measure once more with those values, write every square to the RPT
* (acrex_debug_fnc_coverageExport), end the mission; init3DEN.sqf then quits the game.
*/

// the player on the ground, whatever height mission.sqm gives
if (hasInterface) then { player setPosATL ((getPosATL player select [0, 2]) + [0]) };

// Menu screenshots (tools\menushot.ps1 writes menushot.txt and captures the screen on each "[menushot]ready|..."
// line - the screenshot command leaves the UI out): the controls, the controls again after a relay was placed by
// map click (the open entry must stay), and the connections page.
if (fileExists "menushot.txt") exitWith {
    [] spawn {
        private _until = time + 120;
        waitUntil { sleep 1; time > _until || { !isNil "acrex_debug_initDone" && { !acrex_debug_busy } && { acrex_debug_results isNotEqualTo [] } } };
        private _fnc_ready = {
            params ["_name"];
            sleep 2;
            diag_log text format ["[menushot]ready|%1", _name];
            sleep 4;
        };
        openMap true;
        sleep 1;
        processDiaryLink createDiaryLink ["acrex_debug_coverage", acrex_debug_diaryRecord, ""];
        ["controls"] call _fnc_ready;

        private _run = acrex_debug_run;
        ["click", "large"] call acrex_debug_fnc_coverageChange;
        [[], [2600, 5200], false, false] call acrex_debug_fnc_coverageMapClick;
        sleep 2;
        _until = time + 60;
        waitUntil { sleep 0.5; time > _until || { acrex_debug_run > _run && { !acrex_debug_busy } && { acrex_debug_queue isEqualTo [] } } };
        ["click", ""] call acrex_debug_fnc_coverageChange;
        ["afterRelay"] call _fnc_ready;

        acrex_debug_rxPos = AGLToASL [3100, 6000, 0];
        ["page", "paths"] call acrex_debug_fnc_coverageChange;
        [] call acrex_debug_fnc_coveragePaths;
        ["paths"] call _fnc_ready;

        diag_log text "[menushot]done|true";
        uiNamespace setVariable ["relaydemo_done", true];
        endMission "END1";
        uiSleep 10;
        forceEnd;
    };
};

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
