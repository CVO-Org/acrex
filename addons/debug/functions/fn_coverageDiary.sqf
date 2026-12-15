#include "..\script_component.hpp"

/*
* Author: Zorn
* Writes the controls of the coverage map into the map's diary (Coverage map > Controls), with the current values.
* Called again after every change, so the values in it stay current. Afterwards the page the user works on is shown
* again (acrex_debug_fnc_coverageDiaryShow): updating a record makes the map screen drop the open entry.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] call acrex_debug_fnc_coverageDiary
*
* Public: No
*/

private _fnc_link = { params ["_code", "_text"]; format ["<execute expression='%1'>%2</execute>", _code, _text] };
private _fnc_change = { params ["_what", "_value", "_text"]; [format ["[""%1"", %2] call %3", _what, _value, QFUNC(coverageChange)], _text] call _fnc_link };
private _fnc_head = { params ["_text"]; format ["<font face='PuristaSemibold' size='13' color='%1'>%2</font>", DIARY_HEAD, toUpper _text] };
private _fnc_dim = { params ["_text"]; format ["<font color='%1'>%2</font>", DIARY_DIM, _text] };
private _fnc_pad = { params ["_text", "_width"]; private _out = _text; while { count _out < _width } do { _out = _out + " " }; _out };

// a settings row in a monospace font, so values and buttons line up: label, value, [ - ] [ + ]
private _fnc_row = {
    params ["_what", "_label", "_value"];
    format ["<font face='EtelkaMonospacePro' size='11'><font color='%1'>%2</font><font color='%3'>%4</font>%5  %6</font>",
        DIARY_DIM, [_label, 15] call _fnc_pad, DIARY_VALUE, [_value, 14] call _fnc_pad,
        [_what, -1, "[ - ]"] call _fnc_change, [_what, 1, "[ + ]"] call _fnc_change]
};
// a row of choices: the current one highlighted, the others as links
private _fnc_choices = {
    params ["_what", "_current", "_choices"];
    (_choices apply {
        _x params ["_value", "_text"];
        if (_value isEqualTo _current) then {
            format ["<font face='PuristaBold' color='%1'>[ %2 ]</font>", DIARY_ON, _text]
        } else {
            [_what, str _value, format ["[ %1 ]", _text]] call _fnc_change
        };
    }) joinString "  "
};
private _fnc_pos = {
    params ["_var"];
    private _pos = missionNamespace getVariable [_var, 0];
    if !(_pos isEqualType []) exitWith { ["-"] call _fnc_dim };
    format ["<font color='%1'>%2 / %3</font>", DIARY_VALUE, round (_pos select 0), round (_pos select 1)]
};

private _radio = GVAR(radios) select GVAR(radioIndex);
private _radius = [format ["%1 m", GVAR(radius)], localize LSTRING(diary_wholeMap)] select (GVAR(radius) <= 0);
private _power = [format ["%1 mW", GVAR(power)], format ["%1 W", GVAR(power) / 1000]] select (GVAR(power) >= 1000);
private _status = if (missionNamespace getVariable [QGVAR(busy), false]) then {
    format ["<font color='%1'>%2</font>", DIARY_ON, localize LSTRING(diary_statusBusy)]
} else {
    [format [localize LSTRING(diary_status), count (missionNamespace getVariable [QGVAR(results), []]), missionNamespace getVariable [QGVAR(measuredCell), GVAR(cellSize)]]] call _fnc_dim
};
private _showPaths = format ["[""page"", ""paths""] call %1", QFUNC(coverageChange)];

private _lines = [
    format ["<font face='PuristaBold' size='20' color='%1'>%2</font>", DIARY_TITLE, toUpper localize LSTRING(coverageShort)],
    [format ["%1  ·  %2  ·  %3 %4 m  ·  %5 %6 m  ·  %7", _radio select 0, _power, localize LSTRING(diary_heightShort), GVAR(height), localize LSTRING(diary_grid), GVAR(cellSize), _radius]] call _fnc_dim,
    _status,
    "",

    [localize LSTRING(diary_measure)] call _fnc_head,
    format ["%1     %2",
        [QUOTE([] call FUNC(coverageMeasure)), "» " + localize LSTRING(diary_measureTx)] call _fnc_link,
        [QUOTE([getPosASL player] call FUNC(coverageMeasure)), "» " + localize LSTRING(diary_measureMe)] call _fnc_link],
    format ["%1     %2",
        [QUOTE(GVAR(abort) = true), "» " + localize LSTRING(diary_abort)] call _fnc_link,
        [QUOTE([] call FUNC(coverageClear)), "» " + localize LSTRING(diary_clear)] call _fnc_link],
    format ["%1  %2       %3  %4", [localize LSTRING(diary_transmitter)] call _fnc_dim, [QGVAR(txPos)] call _fnc_pos, [localize LSTRING(diary_receiver)] call _fnc_dim, [QGVAR(rxPos)] call _fnc_pos],
    "",

    [localize LSTRING(diary_click)] call _fnc_head,
    ["click", GVAR(clickMode), [["", localize LSTRING(diary_clickOff)], ["tx", localize LSTRING(diary_clickTx)], ["rx", localize LSTRING(diary_clickRx)]]] call _fnc_choices,
    ["click", GVAR(clickMode), [["large", localize LSTRING(diary_clickLarge)], ["medium", localize LSTRING(diary_clickMedium)], ["remove", localize LSTRING(diary_clickRemove)]]] call _fnc_choices,
    "",

    [localize LSTRING(diary_paths)] call _fnc_head,
    format ["%1     %2     %3",
        [_showPaths + format ["; [] call %1", QFUNC(coveragePaths)], "» " + localize LSTRING(diary_pathsCalc)] call _fnc_link,
        [_showPaths, "» " + localize LSTRING(diary_pathsShow)] call _fnc_link,
        [QUOTE({ deleteMarkerLocal _x } forEach GVAR(pathMarkers); GVAR(pathMarkers) = []), "» " + localize LSTRING(diary_pathsHide)] call _fnc_link],
    "",

    [localize LSTRING(diary_settings)] call _fnc_head,
    ["cell", localize LSTRING(diary_grid), format ["%1 m", GVAR(cellSize)]] call _fnc_row,
    ["radius", localize LSTRING(diary_range), _radius] call _fnc_row,
    ["radio", localize LSTRING(diary_radio), _radio select 0] call _fnc_row,
    ["power", localize LSTRING(diary_power), _power] call _fnc_row,
    ["height", localize LSTRING(diary_heightShort), format ["%1 m", GVAR(height)]] call _fnc_row,
    "",

    [localize LSTRING(diary_layer)] call _fnc_head,
    ["layer", GVAR(layer), [["relay", localize LSTRING(diary_layerRelay)], ["direct", localize LSTRING(diary_layerDirect)], ["gain", localize LSTRING(diary_layerGain)], ["none", localize LSTRING(diary_layerNone)]]] call _fnc_choices,
    "",

    [localize LSTRING(diary_legend)] call _fnc_head,
    format ["%1   %2", [localize LSTRING(diary_legendQuality)] call _fnc_dim, (
        [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10] apply {
            private _c = getArray (configFile >> "CfgMarkerColors" >> format [QGVAR(q%1), _x] >> "color");
            format ["<font face='PuristaBold' color='%1'>%2</font>", (_c select [0, 3]) call BIS_fnc_colorRGBtoHTML, _x * 10]
        }
    ) joinString "  "],
    [localize LSTRING(diary_legendQualityText)] call _fnc_dim,
    format ["%1   %2", [localize LSTRING(diary_legendGain)] call _fnc_dim, (
        [1, 2, 3, 4, 5] apply {
            private _c = getArray (configFile >> "CfgMarkerColors" >> format [QGVAR(g%1), _x] >> "color");
            format ["<font face='PuristaBold' color='%1'>+%2</font>", (_c select [0, 3]) call BIS_fnc_colorRGBtoHTML, [2, 10, 25, 50, 75] select (_x - 1)]
        }
    ) joinString "  "],
    [localize LSTRING(diary_legendGainText)] call _fnc_dim,
    [localize LSTRING(diary_legendUnknownText)] call _fnc_dim
];

private _text = _lines joinString "<br/>";
if (isNil QGVAR(diaryRecord)) then {
    player createDiarySubject [QGVAR(coverage), localize LSTRING(coverageShort)];
    GVAR(diaryRecord) = player createDiaryRecord [QGVAR(coverage), [localize LSTRING(diary_controls), _text]];
} else {
    player setDiaryRecordText [[QGVAR(coverage), GVAR(diaryRecord)], [localize LSTRING(diary_controls), _text]];
};
[] call FUNC(coverageDiaryShow);
