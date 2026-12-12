#include "..\script_component.hpp"

/*
* Author: Zorn
* Adds ACRE2 racks with radios to a relay (usable on foot within 10 m, "external") - on its rack object, if its
* config names one (acrex_relay_fnc_createRackObject) -
* and makes the first rack radio the relay's radio once ACRE2 gave it an ID. Server only.
* The rack radios get the preset of the 3DEN attribute acrex_relay_preset; without one,
* ACRE2 would use the preset of whichever client initialises the rack.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Racks: [[rack class, radio class], ...] <ARRAY>
*
* Return Value:
* None
*
* Example:
* [_object, [["ACRE_VRC103", "ACRE_PRC117F"]]] call acrex_relay_fnc_addRelayRacks
*
* Public: No
*/

params ["_object", "_racks"];

if !(isServer) exitWith {};

// the racks go on a low object at the foot of the relay (acrex_relay_rackObject), see acrex_relay_fnc_createRackObject
private _rackObject = [_object] call FUNC(createRackObject);

private _preset = _object getVariable [QGVAR(preset), ""];
if (_preset isNotEqualTo "") then {
    [_rackObject, _preset] call acre_api_fnc_setVehicleRacksPreset;
};

// condition {true}: with the default {} ACRE2 calls an empty condition for each player (see #3)
[_rackObject, {true}] call acre_api_fnc_initVehicleRacks;

[{ [_this select 1] call acre_api_fnc_areVehicleRacksInitialized }, {
    params ["_object", "_rackObject", "_racks"];

    {
        _x params ["_rackClass", "_radioClass"];
        [_rackObject, [
            _rackClass,
            format ["%1 %2", localize LSTRING(rackName), _forEachIndex + 1],
            localize LSTRING(rackShortName),
            false,
            ["external"],
            [],
            _radioClass,
            [],
            []
        ], false, {true}] call acre_api_fnc_addRackToVehicle;
    } forEach _racks;

    // the first rack radio becomes the relay's radio: its power and on/off state count
    [{
        private _rackIds = [_this select 1] call acre_api_fnc_getVehicleRacks;
        _rackIds isNotEqualTo [] && { (toLower ([_rackIds select 0] call acre_api_fnc_getMountedRackRadio)) find "_id_" > -1 }
    }, {
        params ["_object", "_rackObject"];
        private _rackIds = [_rackObject] call acre_api_fnc_getVehicleRacks;
        private _radio = [_rackIds select 0] call acre_api_fnc_getMountedRackRadio;
        [_object, [["radio", _radio]]] call FUNC(updateRelay);
    }, [_object, _rackObject], 60, {
        params ["_object"];
        WARNING_1("relay %1: no rack radio after 60 s - relay uses its own power",_object);
    }] call CBA_fnc_waitUntilAndExecute;
}, [_object, _rackObject, _racks], 30, {
    params ["_object"];
    WARNING_1("relay %1: ACRE2 racks not initialised after 30 s",_object);
}] call CBA_fnc_waitUntilAndExecute;
