/*
* Author: Zorn
* Builds the speaker station at the base (server): a low terminal with two ACRE2 racks, "external" (usable on foot),
* one AN/PRC-152 (has a loudspeaker) and one AN/PRC-117F (has none), preset mptest.
* Same way as the relay addon mounts its racks (acrex_relay_fnc_initRacks).
*
* Arguments:
* 0: Position ATL <ARRAY>
*
* Return Value:
* Station <OBJECT>
*
* Example:
* [_pos] call mptest_fnc_speakerStation;
*
* Public: No
*/

params ["_pos"];

private _station = createVehicle ["Land_DataTerminal_01_F", _pos, [], 0, "CAN_COLLIDE"];
_station setPosATL _pos;
_station allowDamage false;
missionNamespace setVariable ["mptest_station", _station, true];

[_station, "mptest"] call acre_api_fnc_setVehicleRacksPreset;

// waits for a player whose machine is ready and asks again until ACRE2 answers
[_station, {
    params ["_station"];
    {
        _x params ["_rack", "_radio", "_name"];
        [_station, [_rack, _name, "MPT", false, ["external"], [], _radio, [], []], false, { _x getVariable ["acrex_relay_racksReady", false] }] call acre_api_fnc_addRackToVehicle;
    } forEach [
        ["ACRE_VRC110", "ACRE_PRC152",  "MP-Test PRC-152 (Lautsprecher)"],
        ["ACRE_VRC103", "ACRE_PRC117F", "MP-Test PRC-117F"]
    ];
    ["L01", "INFO", format ["speaker station | racks added at %1, mission time %2 s", (getPosATL _station) apply { round _x }, round CBA_missionTime]] call mptest_fnc_log;
}, [_station]] call acrex_relay_fnc_initRacks;

_station
