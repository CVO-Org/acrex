#include "..\script_component.hpp"

/*
* Author: Zorn
* Connects a Radio Station Rack to an external antenna, on the server, and lays the cable. With or without a radio in it: a radio gets
* the antenna when it is in the rack (acrex_racks_fnc_updateAntennas). When two players ask at the same moment, the first one wins.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Antenna <OBJECT>
* 2: Player who connected it, for the message <OBJECT> (default: objNull)
*
* Return Value:
* Connected <BOOL>
*
* Example:
* [_box, _groundSpike, player] call acrex_racks_fnc_connectServer
*
* Public: No
*/

params [["_object", objNull, [objNull]], ["_antenna", objNull, [objNull]], ["_player", objNull, [objNull]]];

if (!isServer) exitWith { false };

// the server log says why: the player only gets one message for all of them
private _reason = call {
    if (!alive _object || { !([_object] call FUNC(isRack)) }) exitWith { "no rack" };
    if (!isNull ([_object] call FUNC(getExternalAntenna))) exitWith { "already connected" };
    if !([_antenna] call FUNC(isAntennaFree)) exitWith { "antenna gone or used" };
    if (_object distance _antenna > ([_object] call FUNC(getReach))) exitWith { format ["%1 m away", _object distance _antenna] };
    if (([_object] call FUNC(getRadios)) findIf { _x isNotEqualTo "" && { !([_x, _antenna] call FUNC(canUseAntenna)) } } != -1) exitWith { "radio does not fit" };
    ""
};
if (_reason isNotEqualTo "") exitWith {
    INFO_3("%1 not connected to antenna %2: %3",_object,_antenna,_reason);
    if (!isNull _player) then { [QGVAR(notify), [LSTRING(connectFailed)], _player] call CBA_fnc_targetEvent };
    false
};

// one that was lost just now and may have come back with another mast
if ((_object getVariable [QGVAR(antennaPlace), []]) isNotEqualTo []) then { [_object] call FUNC(disconnectServer) };

[_object, _antenna] call FUNC(linkAntenna);
[_object] call FUNC(updateAntennas);

if (!isNull _player) then { [QGVAR(notify), [LSTRING(connected)], _player] call CBA_fnc_targetEvent };

true
