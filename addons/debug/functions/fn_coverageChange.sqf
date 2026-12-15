#include "..\script_component.hpp"

/*
* Author: Zorn
* Changes one setting of the coverage map (a link in the diary) and updates the diary.
* Numbers go one step up or down a fixed list; the layer redraws the map; the radio sets its own power.
*
* Arguments:
* 0: Setting: "cell", "radius", "radio", "power", "height" (1: +1 / -1), "layer", "click" (1: the new value) <STRING>
*    "page": "controls" / "paths", the diary page shown again after updates
*    "click" modes: "" off, "tx" transmitter, "rx" receiver, "large" / "medium" relay, "remove" relay
* 1: Step or value <NUMBER or STRING>
*
* Return Value:
* None
*
* Example:
* ["cell", -1] call acrex_debug_fnc_coverageChange
* ["layer", "gain"] call acrex_debug_fnc_coverageChange
*
* Public: Yes
*/

params ["_what", "_value"];

// one step along a list, from the entry nearest to the current value
private _fnc_step = {
    params ["_list", "_current", "_step"];
    private _index = 0;
    { if (abs (_x - _current) < abs ((_list select _index) - _current)) then { _index = _forEachIndex } } forEach _list;
    _list select ((_index + _step) max 0 min (count _list - 1))
};

switch (_what) do {
    case "cell":   { GVAR(cellSize) = [[25, 50, 75, 100, 150, 200, 300, 500], GVAR(cellSize), _value] call _fnc_step };
    // 0 = the whole map, after the largest range
    case "radius": {
        private _list = [500, 1000, 2000, 3000, 4000, 6000, 8000, 12000, 1e9];
        private _current = [GVAR(radius), 1e9] select (GVAR(radius) <= 0);
        GVAR(radius) = [_list, _current, _value] call _fnc_step;
        if (GVAR(radius) >= 1e9) then { GVAR(radius) = 0 };
    };
    case "radio": {
        GVAR(radioIndex) = (GVAR(radioIndex) + _value) max 0 min (count GVAR(radios) - 1);
        GVAR(power) = (GVAR(radios) select GVAR(radioIndex)) select 5;
    };
    case "power":  { GVAR(power) = [[100, 250, 500, 1000, 2000, 5000, 10000, 20000, 50000, 100000], GVAR(power), _value] call _fnc_step };
    case "height": { GVAR(height) = [[1.5, 3, 5, 10, 20, 30, 50], GVAR(height), _value] call _fnc_step };
    case "layer":  { GVAR(layer) = _value; [] call FUNC(coverageDraw) };
    case "page":   { GVAR(diaryPage) = _value };   // "controls" or "paths": the page shown again after updates
    case "click":  {
        GVAR(clickMode) = _value;
        if (_value isNotEqualTo "") then { hint localize format ["STR_acrex_debug_hint_click_%1", _value] };
    };
};

[] call FUNC(coverageDiary);
