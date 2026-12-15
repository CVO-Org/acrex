#include "..\script_component.hpp"

/*
* Author: Zorn
* Adds ACRE2 racks to an object, reached on foot from outside ("external"). Server only.
* ACRE2 initialises racks through a player, so on an empty server this waits for the first one.
* The racks get the preset of the 3DEN attribute "Radio preset" (acrex_relay_preset); without one, ACRE2 would use the
* preset of whichever client initialises them.
*
* Arguments:
* 0: Object that gets the racks <OBJECT>
* 1: Racks: [[rack class, class of the mounted radio ("" = empty), name], ...] <ARRAY>
* 2: Short name of the racks <STRING>
* 3: Radios can be taken out <BOOL>
* 4: ACRE2 preset, "" = not set <STRING> (default: "")
* 5: Code called once the racks were added, _this: the object <CODE> (default: {})
*
* Return Value:
* None
*
* Example:
* [_terminal, [["ACRE_VRC103", "ACRE_PRC117F", "Relay Radio 1"]], "RLY", false, "default2"] call acrex_relay_fnc_addRacks
*
* Public: No
*/

params ["_object", "_racks", "_shortName", "_removable", ["_preset", ""], ["_onAdded", {}]];

if !(isServer) exitWith {};

if (_preset isNotEqualTo "") then {
    [_object, _preset] call acre_api_fnc_setVehicleRacksPreset;
};

[{ ([] call CBA_fnc_players) isNotEqualTo [] || { isNull (_this select 0) } }, {
    params ["_object"];
    if (isNull _object) exitWith {};

    // condition {true}: with the default {} ACRE2 calls an empty condition for each player (see #3)
    [_object, {true}] call acre_api_fnc_initVehicleRacks;

    [{ isNull (_this select 0) || { [_this select 0] call acre_api_fnc_areVehicleRacksInitialized } }, {
        params ["_object", "_racks", "_shortName", "_removable", "_onAdded"];
        if (isNull _object) exitWith {};

        {
            _x params ["_rackClass", "_radioClass", "_name"];
            [_object, [_rackClass, _name, _shortName, _removable, ["external"], [], _radioClass, [], []], false, {true}] call acre_api_fnc_addRackToVehicle;
        } forEach _racks;

        _object call _onAdded;
    }, _this, 30, {
        params ["_object"];
        WARNING_1("%1: ACRE2 racks not initialised after 30 s",_object);
    }] call CBA_fnc_waitUntilAndExecute;
}, [_object, _racks, _shortName, _removable, _onAdded]] call CBA_fnc_waitUntilAndExecute;
