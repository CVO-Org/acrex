#include "..\script_component.hpp"

/*
* Author: Zorn
* What the Radio Station Rack of a relay tells it (acrex_racks_fnc_getRelayRadios), kept for RACK_CACHE_TIME. Asked again earlier when
* a slot or a mode has changed (the rack's events), or the rack or its external antenna is another one or somewhere else, but never
* more often than every RACK_CACHE_MIN: a rack that is carried moves all the time.
*
* Arguments:
* 0: Rack <OBJECT>
*
* Return Value:
* [[radio ID, ACRE2 antenna, position ASL of its tip, direction, external antenna or objNull], ...] <ARRAY>
*
* Example:
* [_case] call acrex_relay_fnc_getRackRadios
*
* Public: No
*/

params ["_object"];

// only on this machine: [time, external antenna, its position, the rack's position, the answer, time of the last look at them]. An event
// takes the antenna out
private _cache = _object getVariable [QGVAR(rackCache), [-1e6]];
_cache params ["_time", "_oldAntenna", "_oldAntennaPos", "_oldPos", "_radios", ["_looked", -1e6]];

private _now = diag_tickTime;
private _age = _now - _time;
if (_now - _looked < RACK_CACHE_MIN) exitWith { _radios };

private _antenna = _object getVariable [QEGVAR(racks,externalAntenna), objNull];
private _antennaPos = getPosASL _antenna;
private _pos = getPosASL _object;
if (
    _age < RACK_CACHE_TIME
    && { !isNil "_oldAntenna" }
    && { _antenna isEqualTo _oldAntenna }
    && { _pos distance _oldPos < RACK_CACHE_MOVED }
    && { _antennaPos distance _oldAntennaPos < RACK_CACHE_MOVED }
) exitWith {
    _cache set [5, _now];
    _radios
};

_radios = [_object] call EFUNC(racks,getRelayRadios);
_object setVariable [QGVAR(rackCache), [_now, _antenna, _antennaPos, _pos, _radios, _now]];

_radios
