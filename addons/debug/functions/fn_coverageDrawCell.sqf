#include "..\script_component.hpp"

/*
* Author: Zorn
* Creates the marker of one finished square, in the colour of the current layer. Every square gets a marker (alpha 0
* where the layer has no colour), so a layer change only recolours them (acrex_debug_fnc_coverageDraw).
*
* Arguments:
* 0: Result [x, y, quality direct, quality with relays, relay index or -1] <ARRAY>
* 1: Index of the result <NUMBER>
*
* Return Value:
* None
*
* Example:
* [[1000, 1000, 0.2, 0.8, 0], 0] call acrex_debug_fnc_coverageDrawCell
*
* Public: No
*/

params ["_result", "_i"];
([_result] call FUNC(coverageCellColor)) params ["_color", "_alpha"];

// the run in the name: markers of the last map may still wait in the queue for their deletion
private _m = createMarkerLocal [format [QGVAR(c%1_%2), GVAR(run), _i], [_result select 0, _result select 1]];
_m setMarkerShapeLocal "RECTANGLE";
_m setMarkerSizeLocal [GVAR(measuredCell) / 2, GVAR(measuredCell) / 2];
_m setMarkerBrushLocal "SolidFull";
_m setMarkerColorLocal _color;
_m setMarkerAlphaLocal _alpha;
GVAR(cellMarkers) set [_i, _m];
