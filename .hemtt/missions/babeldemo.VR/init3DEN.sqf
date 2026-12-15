// start the preview by itself and close the game after the run, once per game session
if ( uiNamespace getVariable ["babeldemo_started", false] ) exitWith {};
uiNamespace setVariable ["babeldemo_started", true];

// back in the editor after the run: close the editor, and let the main menu quit the game
// (same chain as autotest.VR/init3DEN.sqf)
add3DENEventHandler ["OnMissionPreviewEnd", {
    if !( uiNamespace getVariable ["babeldemo_done", false] ) exitWith {};
    [] spawn {
        uiSleep 1;
        ( findDisplay 0 ) displayAddEventHandler ["ChildDestroyed", {
            params ["_display", "_child"];
            if ( ctrlIDD _child isNotEqualTo 313 ) exitWith {};
            call BIS_fnc_shutdown;
        }];
        ( findDisplay 313 ) closeDisplay 2;
    };
}];

[] spawn {
    waitUntil { !isNull findDisplay 313 };
    uiSleep 3;
    if !( is3DEN ) exitWith {};
    do3DENAction "MissionPreview";
};
