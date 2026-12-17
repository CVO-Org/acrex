#include "..\script_component.hpp"

/*
* Author: Zorn
* One step of a check of which relays a Radio Station Rack reaches (acrex_relay_fnc_startNetworkCheck): takes the answers and sends the
* next requests, at most NETWORK_CHECK_OPEN at a time. ACRE2 calculates one after the other, so while somebody transmits there is only one,
* and none while a transmission waits for an answer. Nothing runs by itself: whoever stops calling this has ended the check.
*
* Arguments:
* 0: Check <HASHMAP>
*
* Return Value:
* It is done <BOOL>
*
* Example:
* [_check] call acrex_relay_fnc_runNetworkCheck
*
* Public: No
*/

params ["_check"];

if (_check get "done") exitWith { true };
private _legs = _check get "legs";

private _fnc_model = { [acre_sys_signal_signalModel, ESTIMATE_MODEL] select (_this == STAGE_ESTIMATE) };
private _open = 0;
{
    _x params ["", "", "", "_arguments", "_stage", "_sent", "_dBm"];
    if (!_sent || { _dBm != SIGNAL_PENDING }) then { continue };
    private _id = format ["%1_%2", _arguments select 0, _stage];
    private _entry = GVAR(legs) getOrDefault [_id, [SIGNAL_PENDING, 0, true]];
    if (_entry select 2) then { _open = _open + 1; continue };

    private _answer = _entry select 0;
    GVAR(legs) deleteAt _id;
    if (_stage == STAGE_ESTIMATE) then {
        _x set [4, [STAGE_REAL, STAGE_REJECTED] select (_answer < LEG_DEAD)];
        _x set [5, false];
    } else {
        _x set [6, _answer];
    };
} forEach _legs;

private _left = _legs select { (_x select 6) == SIGNAL_PENDING };
if (_left isEqualTo [] || { diag_tickTime > (_check get "until") }) exitWith {
    _check set ["done", true];
    true
};

// somebody is heard, or is about to be
private _transmission = diag_tickTime - GVAR(lastSignalRequest) < 1;
private _limit = [NETWORK_CHECK_OPEN, 1] select _transmission;
if (_transmission && { (keys GVAR(legs)) findIf { !("_check_" in _x) && { !("_link_" in _x) && { (GVAR(legs) get _x) select 2 } } } != -1 }) then { _limit = 0 };

// the ones without hope last, one at a time
private _next = (_left select { !(_x select 5) && { (_x select 4) != STAGE_REJECTED } }) + (_left select { !(_x select 5) && { (_x select 4) == STAGE_REJECTED } });
{
    if (_open >= _limit) exitWith {};
    _x params ["", "", "", "_arguments", "_stage"];
    if (_stage == STAGE_REJECTED && { _open > 0 }) exitWith {};
    private _request = +_arguments;
    _request set [0, format ["%1_%2", _arguments select 0, _stage]];
    (_request + [_stage call _fnc_model]) call FUNC(calcLeg);
    _x set [5, true];
    _open = _open + 1;
} forEach _next;

false
