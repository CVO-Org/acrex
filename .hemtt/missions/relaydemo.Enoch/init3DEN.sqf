// Relay demo: start the preview by itself, once per game session.
// Unattended run (tools\relaydemo.ps1, auto.txt): after the measurement the preview ends with relaydemo_done set,
// then the editor closes and the game quits - the same chain as autotest.VR\init3DEN.sqf.
if ( uiNamespace getVariable ["relaydemo_started", false] ) exitWith {};
uiNamespace setVariable ["relaydemo_started", true];

add3DENEventHandler ["OnMissionPreviewEnd", {
    if !( uiNamespace getVariable ["relaydemo_done", false] ) exitWith {};

    [] spawn {
        uiSleep 1;

        // BIS_fnc_shutdown clicks the main menu's exit button - only works with the main menu on top
        ( findDisplay 0 ) displayAddEventHandler ["ChildDestroyed", {
            params ["_display", "_child", "_exitCode"];
            if ( ctrlIDD _child isNotEqualTo 313 ) exitWith {};
            diag_log text "[relaydemo]editor closed - quitting the game";
            call BIS_fnc_shutdown;
        }];

        diag_log text "[relaydemo]measurement done - closing the editor";
        ( findDisplay 313 ) closeDisplay 2;
    };
}];

// start the preview 3 s after the editor is up (as autotest.VR); try again every 5 s until it runs (a popup can swallow a try)
[] spawn {
    waitUntil { !isNull findDisplay 313 };
    uiSleep 3;
    for "_i" from 1 to 12 do {
        if (_i > 1) then { uiSleep 5 };
        if ( !is3DEN || { is3DENPreview } ) exitWith {};
        diag_log text "[relaydemo]starting the preview";
        do3DENAction "MissionPreview";
    };
};
