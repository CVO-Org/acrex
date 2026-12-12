// start the preview by itself, once per game session
if ( uiNamespace getVariable ["babeldemo_started", false] ) exitWith {};
uiNamespace setVariable ["babeldemo_started", true];

[] spawn {
    waitUntil { !isNull findDisplay 313 };
    uiSleep 3;
    if !( is3DEN ) exitWith {};
    do3DENAction "MissionPreview";
};
