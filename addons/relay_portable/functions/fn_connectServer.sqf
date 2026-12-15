#include "..\script_component.hpp"

/*
* Author: Zorn
* Connects the radio of a relay case to a ground spike, on the server, and lays the cable between them.
* Does what ACRE2's own connection does (sys_gsa fnc_connectServer, ACRE2 2.14): the ground spike's antenna replaces
* the radio's antenna. Without ACRE2's check, notification and cable, which all go to the radio's "object": for a
* radio a player mounted, ACRE2 still names that player, so its check would drop the connection once the player walks
* 10 m away. The case keeps its connection itself (acrex_relay_portable_fnc_checkCases) and lays its own cable.
* A radio that is only a few seconds old is connected once it is ready (acrex_relay_portable_fnc_isRadioReady), or
* after READY_TIMEOUT when it has an ID by then. Only one such wait per case: more requests just get the message.
*
* Arguments:
* 0: Relay case <OBJECT>
* 1: Ground spike <OBJECT>
* 2: Player who connected it, for the message <OBJECT> (default: objNull)
* 3: Waited long enough, connect now or never <BOOL> (default: false)
*
* Return Value:
* Connected, false also while it still waits for a new radio <BOOL>
*
* Example:
* [_case, _gsa, player] call acrex_relay_portable_fnc_connectServer
*
* Public: No
*/

params [["_case", objNull, [objNull]], ["_gsa", objNull, [objNull]], ["_player", objNull, [objNull]], ["_waited", false, [false]]];

if !(isServer) exitWith { false };

// another request for this case already waits for its new radio
if (!_waited && { _case getVariable [QGVAR(connecting), false] }) exitWith {
    if (!isNull _player) then { [ QGVAR(notify), [LSTRING(radioStarting)], _player ] call CBA_fnc_targetEvent; };
    false
};

// the server log says why: the player only gets one message for all of them
private _fnc_fail = {
    params ["_case", "_gsa", "_player", "_reason"];
    INFO_3("relay case %1 not connected to ground spike %2: %3",_case,_gsa,_reason);
    if (!isNull _player) then { [ QGVAR(notify), [LSTRING(connectFailed)], _player ] call CBA_fnc_targetEvent; };
    false
};

private _radio = ([_case] call FUNC(getCaseRadio)) param [0, ""];
if (!alive _case || { !alive _gsa } || { _radio isEqualTo "" }) exitWith { [_case, _gsa, _player, "case or ground spike gone, or no radio"] call _fnc_fail };
if ((_gsa getVariable ["acre_sys_gsa_connectedRadio", ""]) isNotEqualTo "") exitWith { [_case, _gsa, _player, "ground spike already used"] call _fnc_fail };
if !([_gsa, _radio] call acre_sys_gsa_fnc_isRadioCompatible) exitWith { [_case, _gsa, _player, "radio does not fit"] call _fnc_fail };
if (_case distance _gsa > CONNECT_DISTANCE) exitWith { [_case, _gsa, _player, format ["%1 m away", _case distance _gsa]] call _fnc_fail };

private _ready = [_radio] call FUNC(isRadioReady);
if (!_ready && { !_waited }) exitWith {
    _case setVariable [QGVAR(connecting), true];
    private _fnc_connect = {
        params ["_case", "_gsa", "_player"];
        if (!isNull _case) then { _case setVariable [QGVAR(connecting), nil] };
        [_case, _gsa, _player, true] call FUNC(connectServer);
    };
    [{
        params ["_case"];
        private _radio = ([_case] call FUNC(getCaseRadio)) param [0, ""];
        _radio isEqualTo "" || { [_radio] call FUNC(isRadioReady) }
    }, _fnc_connect, [_case, _gsa, _player], READY_TIMEOUT, _fnc_connect] call CBA_fnc_waitUntilAndExecute;
    if (!isNull _player) then { [ QGVAR(notify), [LSTRING(radioStarting)], _player ] call CBA_fnc_targetEvent; };
    false
};
// still only the class of a radio, ACRE2 has given it no ID
if (!_ready && { !([_radio] call acre_sys_data_fnc_isRadioInitialized) }) exitWith { [_case, _gsa, _player, "radio has no ID"] call _fnc_fail };

private _state = [_radio, "getState", "externalAntennaConnected"] call acre_sys_data_fnc_dataEvent;
private _connected = !isNil "_state" && { _state isEqualType [] } && { _state param [0, false] };
if (_connected && { !isNull ([_case, _radio] call FUNC(getCaseGroundSpike)) }) exitWith { [_case, _gsa, _player, "radio already connected"] call _fnc_fail };
// connected to a ground spike that is gone: clean up first
if (_connected) then { [_case] call FUNC(disconnectServer) };

// as ACRE2 sys_gsa fnc_connectServer, without its check (see above)
private _componentName = getText (configOf _gsa >> "AcreComponents" >> "componentName");
[_radio, 0, _componentName, call acre_main_fnc_fastHashCreate, true] call acre_sys_components_fnc_attachSimpleComponent;
_gsa setVariable ["acre_sys_gsa_connectedRadio", _radio, true];
[_radio, "setState", ["externalAntennaConnected", [true, _gsa]]] call acre_sys_data_fnc_dataEvent;

_case setVariable [QGVAR(connectedRadio), _radio, true];
[_case, _gsa] call FUNC(createCable);

if (!isNull _player) then { [ QGVAR(notify), [LSTRING(connected)], _player ] call CBA_fnc_targetEvent; };

true
