#include "..\script_component.hpp"

/*
* Author: Zorn
* Adds ACRE2 racks to an object, reached on foot from outside ("external"). Server only.
* ACRE2 initialises racks through a player: on an empty server this waits for the first one (acrex_racks_fnc_initRacks).
* Racks that are missing a while later are added again (acrex_relay_fnc_fillRacks).
* The racks get the preset of the 3DEN attribute "Radio preset" (acrex_relay_preset); without one, ACRE2 would use the
* preset of whichever client initialises them.
*
* Arguments:
* 0: Object that gets the racks <OBJECT>
* 1: Racks: [[rack class, class of the mounted radio ("" = empty), name], ...] <ARRAY>
* 2: Short name of the racks <STRING>
* 3: Radios can be taken out <BOOL>
* 4: ACRE2 preset, "" = not set <STRING> (default: "")
* 5: Code called once after the racks were first added, _this: the object <CODE> (default: {})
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

private _configurations = _racks apply {
    _x params ["_rackClass", "_radioClass", "_name"];
    [_rackClass, _name, _shortName, _removable, ["external"], [], _radioClass, [], []]
};

[_object, {
    params ["_object", "_configurations", "_onAdded"];
    [_object, _configurations] call FUNC(fillRacks);
    _object call _onAdded;
}, [_object, _configurations, _onAdded]] call EFUNC(racks,initRacks);
