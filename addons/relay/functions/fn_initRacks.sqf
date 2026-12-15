#include "..\script_component.hpp"

/*
* Author: Zorn
* Prepares an object for ACRE2 racks and then runs the code that adds them. Server only.
*
* ACRE2 lets a player's machine do this: acre_api_fnc_initVehicleRacks sends that player a single event. A joining
* player is listed (CBA_fnc_players) before ACRE2 has registered its handler there, and the event is lost without a
* trace. So this only asks players whose machine reported ready (acrex_relay_racksReady, set in XEH_postInit), and asks
* again every RACK_INIT_RETRY seconds, e.g. because the player left. On an empty server it waits for the first one.
*
* Arguments:
* 0: Object that gets racks <OBJECT>
* 1: Code that adds them, _this: argument 2. Use RACKS_READY as the condition of acre_api_fnc_addRackToVehicle <CODE>
* 2: Arguments of the code <ANY> (default: [])
*
* Return Value:
* None
*
* Example:
* [_terminal, { systemChat "ready for racks" }] call acrex_relay_fnc_initRacks
*
* Public: No
*/

params ["_object", "_code", ["_args", []]];

if !(isServer) exitWith {};

[{
    isNull (_this select 0) || { ([] call CBA_fnc_players) findIf RACKS_READY != -1 }
}, {
    params ["_object"];
    if (isNull _object) exitWith {};

    if !([_object] call acre_api_fnc_areVehicleRacksInitialized) then {
        [_object, RACKS_READY] call acre_api_fnc_initVehicleRacks;
    };

    [{
        params ["_object"];
        isNull _object || {
            [_object] call acre_api_fnc_areVehicleRacksInitialized
            && { ([] call CBA_fnc_players) findIf RACKS_READY != -1 }
        }
    }, {
        params ["_object", "_code", "_args"];
        if (isNull _object) exitWith {};
        _args call _code;
    }, _this, RACK_INIT_RETRY, {
        INFO_1("%1: ACRE2 racks not initialised yet, trying again",_this select 0);
        _this call FUNC(initRacks);
    }] call CBA_fnc_waitUntilAndExecute;
}, [_object, _code, _args]] call CBA_fnc_waitUntilAndExecute;
