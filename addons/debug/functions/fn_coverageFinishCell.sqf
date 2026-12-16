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
// quality of an answer, QUALITY_UNKNOWN when it never came
private _fnc_px = { params ["_key"]; private _dBm = GVAR(answers) get _key; if (isNil "_dBm") exitWith { QUALITY_UNKNOWN }; if (_dBm < SIGNAL_MIN_VALID) then { 0 } else { 0 max ((_dBm - _min) / (_max - _min)) min 1 } };

private _direct = [["d", _i]] call _fnc_px;
private _best = _direct max 0;
private _via = -1;
// the most a path with a missing answer can reach: only when that beats the best known one, the square is unknown
private _open = parseNumber (_direct == QUALITY_UNKNOWN);
{
    if (_x select 3) then {
        private _legs = [GVAR(px1) select _forEachIndex, [["r", _forEachIndex, _i]] call _fnc_px];
        if (QUALITY_UNKNOWN in _legs) then {
            _open = _open max ([selectMin (_legs apply { [_x, 1] select (_x == QUALITY_UNKNOWN) }), 1] call EFUNC(relay,applyLoss));
        } else {
            private _px = [selectMin _legs, 1] call EFUNC(relay,applyLoss);
            if (_px > _best) then { _best = _px; _via = _forEachIndex };
        };
    };
} forEach GVAR(relayData);

if (_open > _best) then { _best = QUALITY_UNKNOWN; _via = -1 };

private _result = [_x0, _y0, _direct, _best, _via];
private _index = GVAR(results) pushBack _result;
[_result, _index] call FUNC(coverageDrawCell);
