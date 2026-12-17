#include "..\script_component.hpp"

/*
* Author: Zorn
* Init of a deployed relay case (CBA InitPost, every machine; works on the server only).
* The case becomes a Radio Station Rack with one slot (acrex_racks_fnc_initRack), open as long as its lid is, and a relay whose
* antenna is the ground spike its radio is connected to (relay setting "groundSpike"). It relays in Relay Mode, with the station
* name of the rack: acrex_relay_fnc_followRack.
*
* Arguments:
* 0: Relay case <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_case] call acrex_relay_portable_fnc_initCase
*
* Public: No
*/

params ["_case"];

if (!isServer || { is3DEN }) exitWith {};

[{
    params ["_case"];
    if (isNull _case) exitWith {};

    [_case, [
        ["allowedRadios", [_case] call EFUNC(racks,getStartAllowed)],
        ["open",   _case getVariable [QGVAR(lidOpen), false]],
        ["modes",  [_case getVariable [QGVAR(mode), ""]]],
        ["speakers", [[_case getVariable [QEGVAR(racks,start_speaker1), false], _case getVariable [QEGVAR(racks,start_volume1), 0.6]]]],
        ["name",   _case getVariable [QGVAR(name), ""]],
        ["preset", _case getVariable [QEGVAR(relay,preset), ""]]
    ]] call EFUNC(racks,initRack);

    [_case, [
        ["antenna",     CASE_ANTENNA],
        ["height",      0],
        ["power",       CASE_POWER],
        ["rackObject",  _case],
        ["mode",        _case getVariable [QEGVAR(relay,mode), "simple"]],
        ["name",        [_case] call EFUNC(racks,getName)],
        ["active",      ([_case, 0] call EFUNC(racks,getMode)) isEqualTo "relay"]
    ]] call EFUNC(relay,addRelay);

    // the ground spike: acrex_racks_fnc_clearRack
    _case addEventHandler ["Deleted", { [_this select 0] call EFUNC(relay,removeRelay) }];

    [_case] call FUNC(updateCase);
    // the radio and the antenna from the 3DEN attributes
    [_case, [[_case getVariable [QGVAR(radio), ""], _case getVariable [QGVAR(channel), 1]]], _case getVariable [QGVAR(connectAtStart), false]] call EFUNC(racks,fillRack);
}, [_case]] call CBA_fnc_execNextFrame;
