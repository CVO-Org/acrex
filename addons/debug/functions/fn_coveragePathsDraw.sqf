#include "..\script_component.hpp"

/*
* Author: Zorn
* Draws the connections of acrex_debug_fnc_coveragePaths: the best PATHS_DRAWN with signal as lines in their quality
* colour, each with a numbered label, and lists all of them in the diary (Coverage map > Connections).
* The used one over relays is drawn leg by leg, each with its number, its ends and its quality, the weakest one marked.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call acrex_debug_fnc_coveragePathsDraw
*
* Public: No
*/

{ deleteMarkerLocal _x } forEach GVAR(pathMarkers);
GVAR(pathMarkers) = [];
[false] call FUNC(coverageDraw);   // transmitter and receiver markers, squares unchanged

private _fnc_colorClass = { params ["_q"]; if (_q < 0) exitWith { QGVAR(unknown) }; format [QGVAR(q%1), [0, 1 + floor ((_q * 10) min 9.999)] select (_q >= 0.01)] };
private _fnc_html = { params ["_q"]; ((getArray (configFile >> "CfgMarkerColors" >> ([_q] call _fnc_colorClass) >> "color")) select [0, 3]) call BIS_fnc_colorRGBtoHTML };
private _fnc_percent = { params ["_q"]; if (_q == QUALITY_UNKNOWN) exitWith { "?" }; if (_q == QUALITY_SKIPPED) exitWith { localize LSTRING(path_notCalculated) }; format ["%1%2", round (_q * 100), "%"] };
private _fnc_name = {
    params ["_hops", "_kind"];
    if (_kind == 0) exitWith { localize LSTRING(path_direct) };
    format ["%1 %2", localize LSTRING(path_via), _hops joinString " > "]
};
// the weakest legs of a connection, as indices; none when all are the same
private _fnc_weakest = {
    params ["_legs"];
    private _min = selectMin _legs;
    if (_min == selectMax _legs) exitWith { [] };
    private _weakest = [];
    { if (_x == _min) then { _weakest pushBack _forEachIndex } } forEach _legs;
    _weakest
};

// lines and labels
{
    _x params ["_q", "_hops", "_legs", "_points", "_kind", "_used"];
    if (_forEachIndex >= PATHS_DRAWN && { !_used }) then { continue };
    if (_q < 0.01 && { !_used }) then { continue };

    private _rank = _forEachIndex;
    private _legByLeg = _used && { _kind > 0 };
    if (_legByLeg) then {
        private _names = ["TX"] + _hops + ["RX"];
        private _weakest = [_legs] call _fnc_weakest;
        {
            private _a = _points select _forEachIndex;
            private _b = _points select (_forEachIndex + 1);
            private _leg = createMarkerLocal [format [QGVAR(path_%1_%2), _rank, _forEachIndex], _a];
            _leg setMarkerShapeLocal "POLYLINE";
            _leg setMarkerPolylineLocal (_a + _b);
            _leg setMarkerColorLocal ([_x] call _fnc_colorClass);
            private _text = createMarkerLocal [format [QGVAR(pathLeg_%1), _forEachIndex], [((_a select 0) + (_b select 0)) / 2, ((_a select 1) + (_b select 1)) / 2]];
            _text setMarkerTypeLocal "mil_dot";
            _text setMarkerColorLocal ([_x] call _fnc_colorClass);
            _text setMarkerTextLocal format ["%1. %2 > %3 %4%5", _forEachIndex + 1, _names select _forEachIndex, _names select (_forEachIndex + 1), [_x] call _fnc_percent,
                ["", format [" (%1)", localize LSTRING(path_weakest)]] select (_forEachIndex in _weakest)];
            GVAR(pathMarkers) append [_leg, _text];
        } forEach _legs;
    } else {
        private _line = createMarkerLocal [format [QGVAR(path_%1), _rank], _points select 0];
        _line setMarkerShapeLocal "POLYLINE";
        _line setMarkerPolylineLocal flatten _points;
        _line setMarkerColorLocal ([_q] call _fnc_colorClass);
        GVAR(pathMarkers) pushBack _line;
    };

    // the label part way along the line, further for each rank, so labels of shared legs don't cover each other.
    // Near the transmitter when the legs have their own ones in their middle
    private _length = 0;
    for "_s" from 1 to count _points - 1 do { _length = _length + ((_points select _s) distance2D (_points select (_s - 1))) };
    private _target = _length * ([0.25 + 0.1 * (_forEachIndex min 6), 0.05] select _legByLeg);
    private _at = _points select 0;
    for "_s" from 1 to count _points - 1 do {
        private _a = _points select (_s - 1);
        private _b = _points select _s;
        private _d = _a distance2D _b;
        if (_target <= _d) exitWith {
            private _t = _target / (_d max 0.001);
            _at = [(_a select 0) + ((_b select 0) - (_a select 0)) * _t, (_a select 1) + ((_b select 1) - (_a select 1)) * _t];
        };
        _target = _target - _d;
        _at = _b;
    };
    private _label = createMarkerLocal [format [QGVAR(pathLabel_%1), _forEachIndex], _at];
    _label setMarkerTypeLocal "mil_dot";
    _label setMarkerColorLocal ([_q] call _fnc_colorClass);
    _label setMarkerTextLocal format ["#%1 %2 %3%4", _forEachIndex + 1, [_q] call _fnc_percent, [_hops, _kind] call _fnc_name, ["", " *"] select _used];
    GVAR(pathMarkers) pushBack _label;
} forEach GVAR(paths);

// the list in the diary
private _fnc_link = { params ["_code", "_text"]; format ["<execute expression='%1'>%2</execute>", _code, _text] };
private _fnc_dim = { params ["_text"]; format ["<font color='%1'>%2</font>", DIARY_DIM, _text] };
private _power = [format ["%1 mW", GVAR(power)], format ["%1 W", GVAR(power) / 1000]] select (GVAR(power) >= 1000);
private _lines = [
    format ["<font face='PuristaBold' size='20' color='%1'>%2</font>", DIARY_TITLE, toUpper localize LSTRING(diary_paths)],
    [format [localize LSTRING(diary_pathsHeader), GVAR(radios) select GVAR(radioIndex) select 0, _power]] call _fnc_dim,
    format ["%1     %2     %3",
        [format ["[""page"", ""controls""] call %1", QFUNC(coverageChange)], "« " + localize LSTRING(diary_controls)] call _fnc_link,
        [format ["[] call %1", QFUNC(coveragePaths)], "» " + localize LSTRING(diary_pathsRecalc)] call _fnc_link,
        [QUOTE({ deleteMarkerLocal _x } forEach GVAR(pathMarkers); GVAR(pathMarkers) = []), "» " + localize LSTRING(diary_pathsHide)] call _fnc_link],
    ""
];
{
    _x params ["_q", "_hops", "_legs", "", "_kind", "_used"];
    private _names = ["TX"] + _hops + ["RX"];
    private _weakest = [_legs] call _fnc_weakest;
    private _legTexts = [];
    {
        _legTexts pushBack format ["%1 > %2  <font color='%3'>%4</font>%5", _names select _forEachIndex, _names select (_forEachIndex + 1), [_x] call _fnc_html, [_x] call _fnc_percent,
            ["", format [" (%1)", localize LSTRING(path_weakest)]] select (_forEachIndex in _weakest)];
    } forEach _legs;
    private _tag = [["", format ["   <font color='%1'>%2</font>", DIARY_DIM, localize LSTRING(path_chain)]] select (_kind > 1), format ["   <font face='PuristaBold' color='%1'>%2</font>", DIARY_ON, toUpper localize LSTRING(path_used)]] select _used;
    _lines pushBack format ["<font face='EtelkaMonospacePro' size='11' color='%1'>#%2</font>  <font face='PuristaBold' size='14' color='%3'>%4</font>  <font color='%5'>%6</font>%7",
        DIARY_DIM, [str (_forEachIndex + 1), "  "] joinString "" select [0, 3], [_q] call _fnc_html, [_q] call _fnc_percent, DIARY_VALUE, [_hops, _kind] call _fnc_name, _tag];
    _lines pushBack format ["<font face='EtelkaMonospacePro' size='10' color='%1'>       %2</font>", DIARY_DIM, _legTexts joinString "   |   "];
} forEach GVAR(paths);
_lines pushBack "";
_lines pushBack ([localize LSTRING(diary_pathsNote)] call _fnc_dim);

private _text = _lines joinString "<br/>";
if (isNil QGVAR(pathRecord)) then {
    GVAR(pathRecord) = player createDiaryRecord [QGVAR(coverage), [localize LSTRING(diary_paths), _text]];
} else {
    player setDiaryRecordText [[QGVAR(coverage), GVAR(pathRecord)], [localize LSTRING(diary_paths), _text]];
};
[] call FUNC(coverageDiaryShow);

private _usedPath = GVAR(paths) select { _x select 5 } param [0, []];
if (_usedPath isNotEqualTo []) then {
    hint parseText format [localize LSTRING(hint_paths), count GVAR(paths), [_usedPath select 0] call _fnc_percent, "", [_usedPath select 1, _usedPath select 4] call _fnc_name];
};
