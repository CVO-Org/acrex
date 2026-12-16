#include "..\script_component.hpp"

/*
* Author: Zorn
* Keeps the radios of a Radio Station Rack in step with its external antenna, on the server: every mounted radio that can use it has
* it, every other one its own. Can be called at any time, only does what is missing: when a radio is mounted or taken out, when the
* antenna is connected or disconnected, and by acrex_racks_fnc_checkConnections every second.
* - A radio that is only a few seconds old waits until it is ready (acrex_racks_fnc_isRadioReady): ACRE2 would overwrite it.
* - A radio that its player had connected to a ground spike before mounting it: the rack takes the connection over when it has none,
*   otherwise ACRE2's connection ends.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_box] call acrex_racks_fnc_updateAntennas
*
* Public: No
*/

params ["_object"];

if (!isServer || { isNull _object }) exitWith {};

private _antenna = [_object] call FUNC(getExternalAntenna);
private _radios = ([_object] call FUNC(getRadios)) - [""];
// radios that have the external antenna from here, only known to the server
private _with = _object getVariable [QGVAR(antennaRadios), []];

// no longer in the rack, whoever took them out
{ [_x] call FUNC(detachAntenna) } forEach (_with - _radios);
_with = _with arrayIntersect _radios;

{
    private _radio = _x;
    private _has = [_radio] call FUNC(getRadioAntenna);

    // connected by its player before, or over ACRE2's action while in the rack
    if (!isNull _has && { _has isNotEqualTo _antenna } && { !(_radio in _with) }) then {
        [_radio] call FUNC(removeAcreCheck);
        [QGVAR(dropAcreCable), [_has]] call CBA_fnc_globalEvent;
        if ((_has getVariable ["acre_sys_gsa_connectedRadio", ""]) == _radio) then { _has setVariable ["acre_sys_gsa_connectedRadio", "", true] };
        if (isNull _antenna && { _has in ([_object] call FUNC(findAntennas)) }) then {
            [_object, _has] call FUNC(linkAntenna);
            _antenna = _has;
        } else {
            [_radio] call FUNC(detachAntenna);
            _has = objNull;
        };
    };

    if (isNull _antenna || { !([_radio, _antenna] call FUNC(canUseAntenna)) }) then {
        if (_radio in _with) then { [_radio] call FUNC(detachAntenna) };
        _with = _with - [_radio];
        // the next connection waits anew
        GVAR(antennaWaits) deleteAt _radio;
        continue
    };
    if (_has isEqualTo _antenna) then { _with pushBackUnique _radio; continue };

    if !([_radio] call FUNC(isRadioReady)) then {
        // radios from ACRE2's component cargo never get ready: not longer than this
        private _since = GVAR(antennaWaits) getOrDefault [_radio, CBA_missionTime, true];
        if (CBA_missionTime - _since < READY_TIMEOUT || { !([_radio] call acre_sys_data_fnc_isRadioInitialized) }) then { continue };
    };
    GVAR(antennaWaits) deleteAt _radio;
    [_radio, _antenna] call FUNC(attachAntenna);
    _with pushBackUnique _radio;
} forEach _radios;

_object setVariable [QGVAR(antennaRadios), _with];
if (!isNull _antenna) then { [_antenna] call FUNC(updateMark) };
