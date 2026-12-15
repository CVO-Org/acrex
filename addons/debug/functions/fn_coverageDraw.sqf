#include "..\script_component.hpp"

/*
* Author: Zorn
* Draws the coverage map again: transmitter, receiver and relays at once, the squares recoloured for the current
* layer through the marker queue (a slice per frame). Recolours still waiting from an earlier change are dropped.
*
* Arguments:
* 0: Recolour the squares too <BOOL> (optional, default: true)
*
* Return Value:
* None
*
* Example:
* call acrex_debug_fnc_coverageDraw
*
* Public: No
*/

params [["_cells", true, [true]]];

{ deleteMarkerLocal _x } forEach GVAR(staticMarkers);
GVAR(staticMarkers) = [];

if ((missionNamespace getVariable [QGVAR(txPos), 0]) isEqualType []) then {
    private _m = createMarkerLocal [QGVAR(tx), GVAR(txPos)];
    _m setMarkerTypeLocal "mil_triangle";
    _m setMarkerColorLocal "ColorBlack";
    _m setMarkerTextLocal localize LSTRING(marker_transmitter);
    GVAR(staticMarkers) pushBack _m;
};
if ((missionNamespace getVariable [QGVAR(rxPos), 0]) isEqualType []) then {
    private _m = createMarkerLocal [QGVAR(rx), GVAR(rxPos)];
    _m setMarkerTypeLocal "mil_end";
    _m setMarkerColorLocal "ColorBlack";
    _m setMarkerTextLocal localize LSTRING(marker_receiver);
    GVAR(staticMarkers) pushBack _m;
};
{
    private _object = _x get "object";
    private _m = createMarkerLocal [format [QGVAR(relay_%1), _forEachIndex], getPosASL _object];
    _m setMarkerTypeLocal "loc_Transmitter";
    _m setMarkerColorLocal (["ColorGrey", "ColorBlack"] select (_x get "active"));
    _m setMarkerTextLocal format ["R%1 %2, %3 m, %4 W", _forEachIndex, getText (configOf _object >> "displayName"), round getTerrainHeightASL getPosASL _object, ([_x] call EFUNC(relay,getRelayPower)) / 1000];
    GVAR(staticMarkers) pushBack _m;
} forEach (call EFUNC(relay,getRelays));

if (!_cells) exitWith {};

// recolour the squares; drop recolours still waiting (keep the deletions)
GVAR(queue) = (GVAR(queue) select [GVAR(queueIndex), count GVAR(queue)]) select { (_x select 0) == 0 };
GVAR(queueIndex) = 0;
{
    private _marker = GVAR(cellMarkers) param [_forEachIndex, ""];
    if (_marker isNotEqualTo "") then {
        ([_x] call FUNC(coverageCellColor)) params ["_color", "_alpha"];
        GVAR(queue) pushBack [1, _marker, _color, _alpha];
    };
} forEach GVAR(results);
