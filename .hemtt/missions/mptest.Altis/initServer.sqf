// MP test, server: base and respawn, speaker station, relay watcher, survey of the test positions, start checks.
// The relays themselves are placed in mission.sqm (3DEN path of the relay addon); their init fields move them
// onto the nearest hill top (mptest_fnc_placeOnHill).

// base at the main airfield: free spot for the players and the speaker station
private _base = [14640, 16760, 0] findEmptyPosition [0, 150, "Land_DataTerminal_01_F"];
if ( _base isEqualTo [] ) then { _base = [14640, 16760, 0] };
_base set [2, 0];
missionNamespace setVariable ["mptest_base", _base, true];

{
    private _marker = createMarker [_x select 0, _base vectorAdd (_x select 1)];
    _marker setMarkerType "respawn_inf";
    _marker setMarkerText (_x select 2);
} forEach [
    ["respawn_west", [0, -10, 0], "Basis BLUFOR"],
    ["respawn_east", [0, -25, 0], "Basis OPFOR"]
];

// mission.sqm can't know the terrain height: every placed unit onto the ground at the base
{
    _x setPosATL (_base vectorAdd [-10 + (_forEachIndex mod 6) * 3, -10 - floor (_forEachIndex / 6) * 3, 0]);
} forEach (allUnits select { side group _x in [west, east] });

private _station = [_base vectorAdd [12, 0, 0]] call mptest_fnc_speakerStation;

call mptest_fnc_watch;

// state of the player tasks
[] spawn mptest_fnc_taskServer;

// unattended round with two clients (tools\mptest-local.ps1)
if ( fileExists "scenario.txt" ) then { [] spawn mptest_fnc_scenario };

[_base, _station] spawn {
    params ["_base", "_station"];

    // the placed relays are registered a frame after their init
    private _end = diag_tickTime + 30;
    waitUntil {
        uiSleep 0.5;
        private _objects = (call acrex_relay_fnc_getRelays) apply { _x get "object" };
        ((["relay_medium", "relay_large"] findIf { !((missionNamespace getVariable [_x, objNull]) in _objects) }) == -1) || { diag_tickTime > _end }
    };
    // and their terminals the frame after that
    uiSleep 1;

    [[
        [missionNamespace getVariable ["relay_medium", objNull], "medium", "Medium", [1200, 1600, 2000, 2500, 3000, 4000, 5000]],
        [missionNamespace getVariable ["relay_large",  objNull], "large",  "Large",  [2000, 2500, 3000, 3500, 4000, 5000, 6000]]
    ] select { !isNull (_x select 0) }, _base, _station] call mptest_fnc_survey;

    // not in a short round: tools\mptest-local.ps1 -Only
    if ( (["mptest_autoChecks", 1] call BIS_fnc_getParamValue) == 1 && { !(fileExists "scenario.txt" && { "only " in (loadFile "scenario.txt") || { "radio racks" in (loadFile "scenario.txt") } }) } ) then {
        ["start"] call mptest_fnc_runChecks;
    };

    // smoke test (tools: smoke.txt in the mission folder): end the preview once the start checks are done
    if ( !isMultiplayer && { fileExists "smoke.txt" } ) then {
        ["E01", "INFO", "smoke test | start checks done - ending the mission"] call mptest_fnc_log;
        uiNamespace setVariable ["mptest_smokeDone", true];
        endMission "END1";
    };
};
