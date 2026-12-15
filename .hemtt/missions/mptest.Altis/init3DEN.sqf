// MP test, smoke test only: with a file smoke.txt in the mission folder (gitignored, written by whoever runs the
// smoke test), start the preview by itself and quit the game once the start checks are done (initServer.sqf).
// Without smoke.txt the editor behaves as usual. Same chain as the autotest mission (see its init3DEN.sqf).

if !( fileExists "smoke.txt" ) exitWith {};

if ( uiNamespace getVariable ["mptest_smokeStarted", false] ) exitWith {};
uiNamespace setVariable ["mptest_smokeStarted", true];

add3DENEventHandler ["OnMissionPreviewEnd", {
    if !( uiNamespace getVariable ["mptest_smokeDone", false] ) exitWith {};

    [] spawn {
        uiSleep 1;
        ( findDisplay 0 ) displayAddEventHandler ["ChildDestroyed", {
            params ["_display", "_child"];
            if ( ctrlIDD _child isNotEqualTo 313 ) exitWith {};
            diag_log text "[mptest smoke] editor closed - quitting the game";
            call BIS_fnc_shutdown;
        }];
        ( findDisplay 313 ) closeDisplay 2;
    };
}];

[] spawn {
    waitUntil { !isNull findDisplay 313 };
    uiSleep 3;
    if !( is3DEN ) exitWith {};
    diag_log text "[mptest smoke] starting the preview";
    do3DENAction "MissionPreview";
};
