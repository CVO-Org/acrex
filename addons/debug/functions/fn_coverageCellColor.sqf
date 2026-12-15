#include "..\script_component.hpp"

/*
* Author: Zorn
* Colour of one square in the current layer: quality (direct or with relays) in 11 steps from dark red to green,
* the gain by the relays in 5 blues, grey when an answer never came. A square without colour (no gain, layer hidden) gets alpha 0.
*
* Arguments:
* 0: Result [x, y, quality direct, quality with relays, relay index or -1] <ARRAY>
*
* Return Value:
* [marker colour, alpha] <ARRAY>
*
* Example:
* [[1000, 1000, 0.2, 0.8, 0]] call acrex_debug_fnc_coverageCellColor
*
* Public: No
*/

params ["_result"];
_result params ["", "", "_direct", "_relay"];

private _fnc_quality = { params ["_px"]; if (_px == QUALITY_UNKNOWN) exitWith { QGVAR(unknown) }; format [QGVAR(q%1), [0, 1 + floor ((_px * 10) min 9.999)] select (_px >= 0.01)] };
private _color = switch (GVAR(layer)) do {
    case "direct": { [_direct] call _fnc_quality };
    case "relay":  { [_relay] call _fnc_quality };
    case "gain":   {
        if (QUALITY_UNKNOWN in [_direct, _relay]) exitWith { QGVAR(unknown) };
        private _gain = (_relay - _direct) * 100;
        private _step = [2, 10, 25, 50, 75] findIf { _gain < _x };
        if (_step == 0) then { "" } else { format [QGVAR(g%1), [_step, 5] select (_step == -1)] };
    };
    default { "" };
};
[[_color, "ColorBlack"] select (_color isEqualTo ""), [CELL_ALPHA, 0] select (_color isEqualTo "")]
