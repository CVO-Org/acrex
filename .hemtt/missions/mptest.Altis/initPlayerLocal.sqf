// MP test, every player: to the base, radios and languages, actions, watcher, checklist in the diary, start checks.
params ["_player", "_didJIP"];

call mptest_fnc_loadout;
call mptest_fnc_addActions;
call mptest_fnc_watch;

mptest_joinTime = serverTime;
[] spawn mptest_fnc_taskClient;
[] spawn mptest_fnc_chainWatch;

// the server may call functions here now (mptest_fnc_scenario)
_player setVariable ["mptest_clientUp", true, 2];

[_didJIP] spawn {
    params ["_didJIP"];

    // a short round only needs its own cases: tools\mptest-local.ps1 -Only
    if ( fileExists "scenario.txt" && { "only " in (loadFile "scenario.txt") || { "radio racks" in (loadFile "scenario.txt") } } ) exitWith { mptest_checksDone = true };

    // the base comes from the server (published in initServer.sqf)
    private _end = diag_tickTime + 60;
    waitUntil { uiSleep 0.5; !isNil "mptest_base" || { diag_tickTime > _end } };
    if ( !isNil "mptest_base" && { !isServer } ) then {
        player setPosATL (mptest_base vectorAdd [random 10 - 5, random 10 - 5, 0]);
    };

    // the diary lists the teleports, so it waits for the server's survey
    _end = diag_tickTime + 90;
    waitUntil { uiSleep 0.5; !isNil "mptest_points" || { diag_tickTime > _end } };
    call mptest_fnc_diary;

    // the host runs its checks from initServer.sqf (server and player part in one go)
    if ( !isServer && { (["mptest_autoChecks", 1] call BIS_fnc_getParamValue) == 1 } ) then {
        [["start", "jip"] select _didJIP] call mptest_fnc_runChecks;
    };
};
