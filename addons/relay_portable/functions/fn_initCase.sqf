#include "..\script_component.hpp"

/*
* Author: Zorn
* Init of a deployed relay case (CBA InitPost, every machine; works on the server only).
* The case becomes a relay whose antenna is the ground spike its radio is connected to (relay setting "groundSpike"),
* and gets an empty rack for each radio type (CASE_RACKS): a player mounts the relay radio with ACRE2's rack actions.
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
        ["antenna",     CASE_ANTENNA],
        ["height",      0],
        ["power",       CASE_POWER],
        ["rackObject",  _case],
        ["groundSpike", true],
        ["mode",        _case getVariable [QEGVAR(relay,mode), "simple"]],
        ["name",        _case getVariable [QEGVAR(relay,name), ""]],
        ["active",      _case getVariable [QEGVAR(relay,active), true]]
    ]] call EFUNC(relay,addRelay);

    GVAR(cases) pushBackUnique _case;

    // the case is gone: give the ground spike free while ACRE2 still knows the radio (sys_gsa leaves it marked otherwise)
    _case addEventHandler ["Deleted", {
        params ["_case"];
        [_case] call FUNC(disconnectServer);
        [_case] call EFUNC(relay,removeRelay);
    }];

    [_case] call FUNC(addRacks);
}, [_case]] call CBA_fnc_execNextFrame;
