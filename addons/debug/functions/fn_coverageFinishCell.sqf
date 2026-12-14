#include "..\script_component.hpp"

/*
* Author: Zorn
* All answers of one square are in: its quality direct and over the best relay (the weaker of the relay's two legs,
* as the relay addon calculates it). Stores the result and draws the square.
*
* Arguments:
* 0: Index of the square <NUMBER>
*
* Return Value:
* None
*
* Example:
* [0] call acrex_debug_fnc_coverageFinishCell
*
* Public: No
*/

params ["_i"];
(GVAR(cells) select _i) params ["_x0", "_y0"];
GVAR(sens) params ["_min", "_max"];
private _fnc_px = { params ["_dBm"]; if (_dBm < SIGNAL_MIN_VALID) then { 0 } else { 0 max ((_dBm - _min) / (_max - _min)) min 1 } };

private _direct = [GVAR(answers) getOrDefault [["d", _i], -999]] call _fnc_px;
private _best = _direct;
private _via = -1;
{
    if (_x select 3) then {
        private _px = (GVAR(px1) select _forEachIndex) min ([GVAR(answers) getOrDefault [["r", _forEachIndex, _i], -999]] call _fnc_px);
        if (_px > _best) then { _best = _px; _via = _forEachIndex };
    };
} forEach GVAR(relayData);

private _result = [_x0, _y0, _direct, _best, _via];
private _index = GVAR(results) pushBack _result;
[_result, _index] call FUNC(coverageDrawCell);
