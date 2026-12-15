#include "..\script_component.hpp"

/*
* Author: Zorn
* Connects the radio of a relay case to a ground spike, on the server, and lays the cable between them.
* Does what ACRE2's own connection does (sys_gsa fnc_connectServer, ACRE2 2.14): the ground spike's antenna replaces
* the radio's antenna. Without ACRE2's check, notification and cable, which all go to the radio's "object": for a
* radio a player mounted, ACRE2 still names that player, so its check would drop the connection once the player walks
* 10 m away. The case keeps its connection itself (acrex_relay_portable_fnc_checkCases) and lays its own cable.
*
* Arguments:
* 0: Relay case <OBJECT>
* 1: Ground spike <OBJECT>
* 2: Player who connected it, for the message <OBJECT> (default: objNull)
*
* Return Value:
* Connected <BOOL>
*
* Example:
* [_case, _gsa, player] call acrex_relay_portable_fnc_connectServer
*
* Public: No
*/

params [["_case", objNull, [objNull]], ["_gsa", objNull, [objNull]], ["_player", objNull, [objNull]]];

if !(isServer) exitWith { false };

private _fnc_fail = {
    if (!isNull _player) then { [ QGVAR(notify), [localize LSTRING(connectFailed)], _player ] call CBA_fnc_targetEvent; };
    false
};

private _radio = ([_case] call FUNC(getCaseRadio)) param [0, ""];
if (!alive _case || { !alive _gsa } || { _radio isEqualTo "" }) exitWith { call _fnc_fail };
if ((_gsa getVariable ["acre_sys_gsa_connectedRadio", ""]) isNotEqualTo "") exitWith { call _fnc_fail };
if !([_gsa, _radio] call acre_sys_gsa_fnc_isRadioCompatible) exitWith { call _fnc_fail };
if (_case distance _gsa > CONNECT_DISTANCE) exitWith { call _fnc_fail };

private _state = [_radio, "getState", "externalAntennaConnected"] call acre_sys_data_fnc_dataEvent;
if (!isNil "_state" && { _state isEqualType [] } && { _state param [0, false] }) exitWith { call _fnc_fail };

// as ACRE2 sys_gsa fnc_connectServer, without its check (see above)
private _componentName = getText (configOf _gsa >> "AcreComponents" >> "componentName");
[_radio, 0, _componentName, call acre_main_fnc_fastHashCreate, true] call acre_sys_components_fnc_attachSimpleComponent;
_gsa setVariable ["acre_sys_gsa_connectedRadio", _radio, true];
[_radio, "setState", ["externalAntennaConnected", [true, _gsa]]] call acre_sys_data_fnc_dataEvent;

_case setVariable [QGVAR(connectedRadio), _radio, true];
[_case, _gsa] call FUNC(createCable);

if (!isNull _player) then { [ QGVAR(notify), [localize LSTRING(connected)], _player ] call CBA_fnc_targetEvent; };

true
