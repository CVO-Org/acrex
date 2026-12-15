#include "..\script_component.hpp"

/*
* Author: Zorn
* Adds the empty racks to a relay case (server): one per radio type (CASE_RACKS), reached from outside, the radio
* removable. ACRE2's own rack actions (Racks > Rack > Mount radio) only offer a radio its rack takes.
* Same waiting as acrex_relay_fnc_addRelayRacks: ACRE2 initialises racks through a player.
* 3DEN attributes of the case: "Radio at start" (acrex_relay_portable_radio) mounts that radio in its rack, "Connect
* ground spike at start" (acrex_relay_portable_connectAtStart) then connects it to the nearest free ground spike,
* "Radio preset" (acrex_relay_preset) is the ACRE2 preset of the racks.
*
* Arguments:
* 0: Relay case <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_case] call acrex_relay_portable_fnc_addRacks
*
* Public: No
*/

params ["_case"];

if !(isServer) exitWith {};

private _preset = _case getVariable [QEGVAR(relay,preset), ""];
if (_preset isNotEqualTo "") then {
    [_case, _preset] call acre_api_fnc_setVehicleRacksPreset;
};

[{ ([] call CBA_fnc_players) isNotEqualTo [] || { isNull (_this select 0) } }, {
    params ["_case"];
    if (isNull _case) exitWith {};
    // condition {true}: with the default {} ACRE2 calls an empty condition for each player
    [_case, {true}] call acre_api_fnc_initVehicleRacks;
    [{ isNull (_this select 0) || { [_this select 0] call acre_api_fnc_areVehicleRacksInitialized } }, {
        params ["_case"];
        if (isNull _case) exitWith {};
        private _startRadio = _case getVariable [QGVAR(radio), ""];
        {
            _x params ["_rackClass", "_radioClass"];
            private _radioName = getText (configFile >> "CfgWeapons" >> _radioClass >> "displayName");
            [_case, [
                _rackClass,
                format [localize LSTRING(rackName), _radioName],
                localize LSTRING(rackShortName),
                true,
                ["external"],
                [],
                ["", _radioClass] select (_radioClass == _startRadio),
                [],
                []
            ], false, {true}] call acre_api_fnc_addRackToVehicle;
        } forEach CASE_RACKS;

        if (_startRadio isNotEqualTo "" && { _case getVariable [QGVAR(connectAtStart), false] }) then {
            // the radio gets its ID from ACRE2 a moment later
            [{ isNull _this || { ([_this] call FUNC(getCaseRadio)) isNotEqualTo [] } }, {
                if (isNull _this) exitWith {};
                private _gsa = [_this, ([_this] call FUNC(getCaseRadio)) select 0] call FUNC(findGroundSpike);
                if (isNull _gsa) exitWith { WARNING_1("relay case %1: no free ground spike within reach to connect at start",_this); };
                [_this, _gsa] call FUNC(connectServer);
            }, _case, 60, {
                WARNING_1("relay case %1: radio at start not mounted after 60 s",_this);
            }] call CBA_fnc_waitUntilAndExecute;
        };
    }, [_case], 30, {
        params ["_case"];
        WARNING_1("relay case %1: ACRE2 racks not initialised after 30 s",_case);
    }] call CBA_fnc_waitUntilAndExecute;
}, [_case]] call CBA_fnc_waitUntilAndExecute;
