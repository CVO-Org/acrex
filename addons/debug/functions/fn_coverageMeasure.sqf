#include "..\script_component.hpp"

/*
* Author: Zorn
* Measures the coverage map from the transmitter (acrex_debug_txPos) with the current settings: for every land square
* within the range, the signal to a receiver of the same radio in the middle of the square - direct, and over each
* relay. Uses ACRE2's signal extension directly, like the relay addon. Squares appear on the map as they finish,
* nearest first. A running measurement is stopped and replaced.
*
* Arguments:
* 0: Transmitter position ASL (ground) <ARRAY> (optional, default: acrex_debug_txPos)
*
* Return Value:
* None
*
* Example:
* [getPosASL player] call acrex_debug_fnc_coverageMeasure
*
* Public: Yes
*/

if (!canSuspend) exitWith { _this spawn FUNC(coverageMeasure) };
// only a position: a bare "call" would hand in the caller's arguments (the module object)
params [["_txGround", [], [[]], [2, 3]]];
if (_txGround isEqualTo []) then { _txGround = missionNamespace getVariable [QGVAR(txPos), getPosASL player] };
if (count _txGround == 2) then { _txGround = AGLToASL (_txGround + [0]) };

// a measurement is running: stop it first
if (GVAR(busy)) then {
    GVAR(abort) = true;
    waitUntil { !GVAR(busy) };
};
GVAR(busy) = true;
GVAR(abort) = false;
GVAR(run) = (missionNamespace getVariable [QGVAR(run), 0]) + 1;
GVAR(txPos) = _txGround;
GVAR(answers) = createHashMap;
GVAR(pending) = createHashMap;
[] call FUNC(coverageClearCells);   // the old squares go through the marker queue
GVAR(results) = [];
GVAR(measuredCell) = GVAR(cellSize);
[] call FUNC(coverageDiary);
[] call FUNC(coverageDraw);   // transmitter, receiver and relays

(GVAR(radios) select GVAR(radioIndex)) params ["_radioName", "_sensMin", "_sensMax", "_ant", "_f"];
GVAR(sens) = [_sensMin, _sensMax];
private _mW = GVAR(power);
private _txPos = _txGround vectorAdd [0, 0, GVAR(height)];
private _rxHeight = 1.5;

// the relays as the relay addon sees them: those that forward the frequency, over the radio that does it
GVAR(relayData) = (call EFUNC(relay,getRelays)) apply {
    private _radio = [_x, _f, "", ""] call EFUNC(relay,getForwardRadio);
    if (isNil "_radio") then { _radio = "" };
    ([_x, _radio] call EFUNC(relay,getRelayAntenna)) params ["_pos", "", "_relayAnt"];
    [_pos, _relayAnt, [_x, _radio] call EFUNC(relay,getRelayPower), _radio isNotEqualTo "", _radio]
};

// the squares, nearest first, so the map fills from the transmitter outwards
private _cell = GVAR(cellSize);
private _radius = GVAR(radius);
_txPos params ["_txX", "_txY"];
private _xMin = 0;
private _xMax = worldSize;
private _yMin = 0;
private _yMax = worldSize;
if (_radius > 0) then {
    _xMin = 0 max (_cell * floor ((_txX - _radius) / _cell));
    _xMax = worldSize min (_txX + _radius);
    _yMin = 0 max (_cell * floor ((_txY - _radius) / _cell));
    _yMax = worldSize min (_txY + _radius);
};
private _estimate = ((_xMax - _xMin) / _cell) * ((_yMax - _yMin) / _cell);
if (_estimate > COVERAGE_MAX_CELLS * 2) exitWith {
    GVAR(busy) = false;
    hint format [localize LSTRING(hint_tooMany), round _estimate, COVERAGE_MAX_CELLS];
};
private _cells = [];
isNil {
    for "_x0" from _xMin + _cell / 2 to _xMax step _cell do {
        for "_y0" from _yMin + _cell / 2 to _yMax step _cell do {
            private _d = [_x0, _y0] distance2D [_txX, _txY];
            if ((_radius <= 0 || { _d <= _radius }) && { !surfaceIsWater [_x0, _y0] }) then { _cells pushBack [_d, _x0, _y0] };
        };
    };
    _cells sort true;
};
if (count _cells > COVERAGE_MAX_CELLS) exitWith {
    GVAR(busy) = false;
    hint format [localize LSTRING(hint_tooMany), count _cells, COVERAGE_MAX_CELLS];
};
GVAR(cells) = _cells apply { [_x select 1, _x select 2, getTerrainHeightASL [_x select 1, _x select 2]] };
GVAR(cellLeft) = GVAR(cells) apply { 1 + count GVAR(relayData) };
private _total = count GVAR(cells);
diag_log text format ["[acrex_debug] coverage: measuring %1 squares of %2 m, %3 %4 mW from %5", _total, _cell, _radioName, _mW, _txGround];

// leg 1 once per relay: transmitter -> relay (received by the relay's radio); needed before any square is finished
{
    _x params ["_pos", "_relayAnt"];
    [["t", _forEachIndex], _txPos, _ant, _pos, _relayAnt, _f, _mW] call FUNC(coverageRequest);
} forEach GVAR(relayData);
[] call FUNC(coverageWaitPending);
GVAR(px1) = [];
{
    private _dBm = GVAR(answers) get ["t", _forEachIndex];
    GVAR(px1) pushBack (switch (true) do {
        case ((_x select 4) isEqualTo ""): { 0 };
        case (isNil "_dBm"): { QUALITY_UNKNOWN };
        default { [_dBm, _x select 4] call EFUNC(relay,dbmToPx) };
    });
} forEach GVAR(relayData);

{
    if (GVAR(abort)) exitWith {};
    _x params ["_x0", "_y0", "_z"];
    private _rxPos = [_x0, _y0, _z + _rxHeight];
    private _i = _forEachIndex;
    [["d", _i], _txPos, _ant, _rxPos, _ant, _f, _mW] call FUNC(coverageRequest);
    {
        _x params ["_pos", "_relayAnt", "_relayMW"];
        [["r", _forEachIndex, _i], _pos, _relayAnt, _rxPos, _ant, _f, _relayMW] call FUNC(coverageRequest);
    } forEach GVAR(relayData);
    if (_i mod 100 == 0) then { hintSilent format [localize LSTRING(hint_progress), _i, _total] };
} forEach GVAR(cells);
[] call FUNC(coverageWaitPending);

// the squares with answers that never came; an answer that still comes now is dropped, or it would finish its square twice
private _lost = count GVAR(pending);
GVAR(pending) = createHashMap;
if !(GVAR(abort)) then { { if (_x > 0) then { [_forEachIndex] call FUNC(coverageFinishCell) } } forEach GVAR(cellLeft) };
diag_log text format ["[acrex_debug] coverage: %1 - %2 of %3 squares, %4 answers, %5 missing", ["done", "stopped"] select GVAR(abort), count GVAR(results), _total, count GVAR(answers), _lost];

private _unknown = { QUALITY_UNKNOWN in [_x select 2, _x select 3] } count GVAR(results);
private _missing = if (_unknown == 0) then { "" } else { "<br/><br/>" + format [localize LSTRING(hint_unknown), _unknown] };
hint parseText (format [
    localize LSTRING(hint_done),
    count GVAR(results), _cell, _radioName,
    (GVAR(px1) apply { [format ["%1%2", round (_x * 100), "%"], "?"] select (_x == QUALITY_UNKNOWN) }) joinString " | "
] + _missing);
GVAR(busy) = false;
