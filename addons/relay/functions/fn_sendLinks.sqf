#include "..\script_component.hpp"

/*
* Author: Zorn
* Fills this client's map of which relay reaches which, a few requests at a time (LINKS_OPEN), so calls that are going on
* don't wait: takes the answers that have come and sends the next ones of acrex_relay_fnc_checkLinks. Runs every frame.
* With the multipath model, which can take seconds for a path without contact, the fast model LOS Simple is asked first.
* A link it finds nothing for (LEG_DEAD) counts as no contact, and the real model is only asked while nobody transmits,
* one link at a time - and after such a request took longer than REJECTED_SLOW for nothing, the next one waits LINK_RETRY.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call acrex_relay_fnc_sendLinks
*
* Public: No
*/

if (GVAR(linkOpen) isEqualTo [] && { GVAR(linkQueue) isEqualTo [] && { GVAR(linkRejected) isEqualTo [] } }) exitWith {};

private _now = diag_tickTime;

private _fnc_store = {
    params ["_key", "_dBm", "_signature", ["_rejected", false]];
    GVAR(links) set [_key, [_dBm, _signature, _rejected, _now]];
    GVAR(linkRevision) = GVAR(linkRevision) + 1;
};

// the answers
private _open = [];
{
    _x params ["_legId", "_key", "_stage", "_signature", "_sent"];
    (GVAR(legs) getOrDefault [_legId, []]) params [["_dBm", SIGNAL_PENDING], "", ["_waiting", false], "", "", "", ["_duration", 0]];

    if (_waiting && { _now - _sent < REJECTED_TIMEOUT }) then { _open pushBack _x; continue };
    GVAR(legs) deleteAt _legId;

    // the answer got lost: once more
    if (_waiting || { _dBm == SIGNAL_PENDING }) then {
        ([GVAR(linkQueue), GVAR(linkRejected)] select (_stage == STAGE_REJECTED)) pushBack [_key, _stage, _signature];
        continue
    };

    GVAR(linkDuration) = _duration;
    if (_stage == STAGE_ESTIMATE) then {
        if (_dBm < LEG_DEAD) then {
            [_key, SIGNAL_NONE, _signature, true] call _fnc_store;
            GVAR(linkRejected) pushBack [_key, STAGE_REJECTED, _signature];
        } else {
            GVAR(linkQueue) pushBack [_key, STAGE_REAL, _signature];
        };
    } else {
        [_key, _dBm, _signature] call _fnc_store;
    };
} forEach GVAR(linkOpen);
GVAR(linkOpen) = _open;

private _fnc_send = {
    params ["_key", "_stage", "_signature"];
    _key params ["", "", "_frequency"];

    // a relay that was removed since the last check
    private _keyFrom = (_signature select 1) select 0;
    private _keyTo = (_signature select 2) select 0;
    if !(_keyFrom in GVAR(linkPlaces) && { _keyTo in GVAR(linkPlaces) }) exitWith {};
    (GVAR(linkPlaces) get _keyFrom) params ["_fromPos", "_fromDir", "_fromAntenna"];
    (GVAR(linkPlaces) get _keyTo) params ["_toPos", "_toDir", "_toAntenna"];
    if (_fromPos distance _toPos > MAX_LEG_DISTANCE) exitWith { [_key, SIGNAL_NONE, _signature] call _fnc_store };

    private _ask = ASK_ALWAYS;
    if (_stage == STAGE_REJECTED) then { _ask = ASK_REJECTED };
    GVAR(linkRequests) = GVAR(linkRequests) + 1;
    private _legId = format ["acrex_relay_link_%1", GVAR(linkRequests)];
    [
        _legId,
        _fromPos, _fromDir, _fromAntenna,
        _toPos, _toDir, _toAntenna,
        _frequency, _signature select 3,
        [acre_sys_signal_signalModel, ESTIMATE_MODEL] select (_stage == STAGE_ESTIMATE),
        _ask
    ] call FUNC(calcLeg);
    GVAR(linkOpen) pushBack [_legId, _key, _stage, _signature, _now];
};

private _limit = [LINKS_OPEN, 1] select (GVAR(linkDuration) > LINK_SLOW);
while { count GVAR(linkOpen) < _limit && { GVAR(linkQueue) isNotEqualTo [] } } do {
    (GVAR(linkQueue) deleteAt 0) call _fnc_send;
};

if (
    GVAR(linkRejected) isNotEqualTo []
    && { GVAR(linkOpen) isEqualTo [] }
    && { acre_sys_core_keyedMicRadios isEqualTo [] }
    && { (GVAR(rejected) select 0) isEqualTo "" }
    && { (GVAR(rejected) select 2) <= REJECTED_SLOW || { _now - (GVAR(rejected) select 3) > LINK_RETRY } }
) then {
    (GVAR(linkRejected) deleteAt 0) call _fnc_send;
};
