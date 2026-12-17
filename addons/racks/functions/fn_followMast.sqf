#include "..\script_component.hpp"

/*
* Author: Zorn
* A player has put a mast on the ground spike of a Radio Station Rack, or taken it off (ACRE2 sys_gsa fnc_handleMast, 2.14): the rack
* goes on with the new one. Server only.
* ACRE2 makes the new ground spike while the old one still stands there, so it ends up 2 m and more away, and after a few changes out of
* reach. The server replaces it with one of its own where the old one stood. Moving it is not enough: the other machines never hear of a
* new position of such a static object, only of where it was created.
*
* Arguments:
* 0: Object <OBJECT>
* 1: The new ground spike <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_box, _groundSpike] call acrex_racks_fnc_followMast
*
* Public: No
*/

params ["_object", "_new"];

if (_object getVariable [QGVAR(mastChange), false]) exitWith {};
_object setVariable [QGVAR(mastChange), true];

private _old = _object getVariable [QGVAR(externalAntenna), objNull];
// the old one is gone one frame after ACRE2 deleted it, in multiplayer maybe a bit later
[{
    params ["", "", "_old"];
    isNull _old
}, {
    params ["_object", "_new"];
    if (isNull _object) exitWith {};
    _object setVariable [QGVAR(mastChange), nil];

    private _place = _object getVariable [QGVAR(antennaPlace), []];
    // disconnected meanwhile, or the new one destroyed: ACRE2's connection must not stay, checkConnections does the rest
    if (_place isEqualTo [] || { !alive _new }) exitWith { [_object] call FUNC(updateAntennas) };
    _place params ["", "_pos", "_dir"];

    // what ACRE2 has connected to the one that goes
    private _radio = _new getVariable ["acre_sys_gsa_connectedRadio", ""];
    if (_radio isNotEqualTo "") then { [_radio] call FUNC(removeAcreCheck) };
    [QGVAR(dropAcreCable), [_new]] call CBA_fnc_globalEvent;

    // created at its final place, direction and exact position in the same frame. Always upright, as ACRE2 sets one up (sys_gsa
    // fnc_deploy): a tilted mast would stand up to a metre off
    private _antenna = createVehicle [typeOf _new, ASLToATL _pos, [], 0, "CAN_COLLIDE"];
    _antenna setVectorDirAndUp [vectorNormalized [_dir select 0, _dir select 1, 0], [0, 0, 1]];
    _antenna setPosASL _pos;
    INFO_5("%1: mast change, ground spike %2 at %3 replaced by %4 at %5",_object,_new,getPosASL _new,_antenna,getPosASL _antenna);
    deleteVehicle _new;

    [_object, _antenna] call FUNC(linkAntenna);
    [_object] call FUNC(updateAntennas);
}, [_object, _new, _old], 1, {
    // the old one still stands: no mast change
    params ["_object"];
    if (!isNull _object) then { _object setVariable [QGVAR(mastChange), nil] };
}] call CBA_fnc_waitUntilAndExecute;
