#include "..\script_component.hpp"

/*
* Author: Zorn
* Writes the last coverage map to the RPT, one greppable line each, for tools\relaydemo-map.py:
* meta, tx, relay, h (terrain heights every 100 m, one row per line), cell, done.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call acrex_debug_fnc_coverageExport
*
* Public: Yes
*/

diag_log text format ["[coverage]meta|%1|%2|%3|%4", worldName, worldSize, GVAR(measuredCell), GVAR(radius)];
diag_log text format ["[coverage]tx|%1|%2|%3", GVAR(txPos) select 0, GVAR(txPos) select 1, (GVAR(txPos) select 2) + GVAR(height)];
{
    ([_x] call EFUNC(relay,getRelayAntenna)) params ["_pos"];
    diag_log text format ["[coverage]relay|%1|%2|%3|%4|%5|%6", _forEachIndex, typeOf (_x get "object"), _pos select 0, _pos select 1, _pos select 2, [_x] call EFUNC(relay,getRelayPower)];
} forEach (call EFUNC(relay,getRelays));
private _step = 100;
for "_j" from 0 to floor (worldSize / _step) do {
    private _row = [];
    for "_i" from 0 to floor (worldSize / _step) do { _row pushBack round getTerrainHeightASL [_i * _step, _j * _step] };
    diag_log text format ["[coverage]h|%1|%2", _j, _row joinString ","];
};
{
    _x params ["_x0", "_y0", "_direct", "_relay", "_via"];
    diag_log text format ["[coverage]cell|%1|%2|%3|%4|%5", _x0, _y0, _direct toFixed 3, _relay toFixed 3, _via];
} forEach GVAR(results);
diag_log text "[coverage]done|true";
