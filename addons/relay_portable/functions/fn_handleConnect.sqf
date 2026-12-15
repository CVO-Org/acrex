#include "..\script_component.hpp"

/*
* Author: Zorn
* Server handler of ACRE2's event acre_sys_gsa_connectGsa, right after ACRE2's own one: ACRE2 has connected the radio of
* a relay case to a ground spike, or refused to. Takes the connection over (acrex_relay_portable_fnc_adoptConnection).
* After a mast change (sys_gsa fnc_handleMast, ACRE2 2.14) two things are put right first:
* - ACRE2 makes a new ground spike while the old one still stands there, so the new one ends up 2 m and more away, and
*   after a few changes out of reach. The server replaces it with one of its own where the old one stood. Moving it is
*   not enough: the other machines never hear of a new position of such a static object, only of where it was created.
* - ACRE2 connects nothing when it could not disconnect the old one (the radio's "object" is gone, e.g. the case it was
*   in before). The case connects the new one itself in any case.
* It is a mast change when ACRE2 disconnected the case's ground spike less than MAST_CHANGE_TIME ago, that one is gone
* and the new one is of the other type, within reach of the old place. Other ground spikes are not touched, and a ground
* spike disconnected at the case is never connected again: acrex_relay_portable_fnc_disconnectServer forgets it.
*
* Arguments:
* 0: Ground spike <OBJECT>
* 1: Radio ID <STRING>
*
* Return Value:
* None
*
* Example:
* [_gsa, _radio] call acrex_relay_portable_fnc_handleConnect
*
* Public: No
*/

params [["_gsa", objNull, [objNull]], ["_radio", "", [""]]];

if (!isServer || { isNull _gsa } || { _radio isEqualTo "" }) exitWith {};

private _case = GVAR(cases) select { !isNull _x && { _radio in ([_x] call FUNC(getCaseRadio)) } } param [0, objNull];
if (isNull _case) exitWith {};

(_case getVariable [QGVAR(groundSpike), []]) params [["_old", objNull], ["_type", ""], ["_pos", [0, 0, 0]], ["_dir", [0, 1, 0]], ["_ended", -1]];

private _maybeMast = _ended >= 0
    && { CBA_missionTime - _ended < MAST_CHANGE_TIME }
    && { typeOf _gsa != _type }
    && { getPosASL _gsa vectorDistance _pos < CONNECT_DISTANCE };
if (!_maybeMast) exitWith { [_gsa, _radio] call FUNC(adoptConnection) };

// the old one is gone one frame after ACRE2 deleted it, in multiplayer maybe a bit later
[_radio] call FUNC(removeAcreCheck);
_case setVariable [QGVAR(mastChange), true];

[{
    params ["", "", "", "_old"];
    isNull _old
}, {
    params ["_case", "_gsa", "_radio", "", "_pos", "_dir"];
    if (isNull _case) exitWith {};
    _case setVariable [QGVAR(mastChange), nil];
    if (isNull _gsa) exitWith {};

    // disconnected at the case meanwhile, radio taken out, or ground spike destroyed: nothing to put right
    if ((_case getVariable [QGVAR(groundSpike), []]) isEqualTo [] || { !alive _gsa } || { !(_radio in ([_case] call FUNC(getCaseRadio))) }) exitWith {
        // ACRE2's cable must not stay without its check, which is removed above
        if !([_gsa, _radio] call FUNC(adoptConnection)) then { [ QGVAR(dropAcreCable), [_gsa] ] call CBA_fnc_globalEvent };
    };

    // created at its final place, the only one the other machines are sure to get; direction and exact position in the
    // same frame. Always upright, as ACRE2 sets one up (sys_gsa fnc_deploy): a tilted mast would stand up to a metre off
    private _new = createVehicle [typeOf _gsa, ASLToATL _pos, [], 0, "CAN_COLLIDE"];
    _new setVectorDirAndUp [vectorNormalized [_dir select 0, _dir select 1, 0], [0, 0, 1]];
    _new setPosASL _pos;
    INFO_5("relay case %1: mast change, ground spike %2 at %3 replaced by %4 at %5",_case,_gsa,getPosASL _gsa,_new,getPosASL _new);

    // ACRE2's connection to the one that goes, if it made one, and its cable
    [_case] call FUNC(disconnectServer);
    [ QGVAR(dropAcreCable), [_gsa] ] call CBA_fnc_globalEvent;
    deleteVehicle _gsa;

    [_case, _new] call FUNC(connectServer);
}, [_case, _gsa, _radio, _old, _pos, _dir], 1, {
    // the old one still stands: no mast change
    params ["_case", "_gsa", "_radio"];
    if (isNull _case) exitWith {};
    _case setVariable [QGVAR(mastChange), nil];
    [_gsa, _radio] call FUNC(adoptConnection);
}] call CBA_fnc_waitUntilAndExecute;
