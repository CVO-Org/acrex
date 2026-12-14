#include "..\script_component.hpp"

/*
* Author: Zorn
* Sets up the coverage map on this machine: settings from the module, the controls in the map's diary, the map click.
* Once per machine; a second module only takes over its settings.
*
* Arguments:
* 0: Module <OBJECT> (optional, objNull: defaults)
*
* Return Value:
* None
*
* Example:
* [objNull] call acrex_debug_fnc_coverageInit
*
* Public: Yes
*/

params [["_logic", objNull]];

// [name, sensitivityMin, sensitivityMax (CfgAcreComponents), antenna (default component), frequency in MHz (channel 1 of
// the default preset), power in mW]
GVAR(radios) = [
    ["AN/PRC-343",  -110, -50, "ACRE_2HALFINCH_UHF_TNC", 2400,   100],
    ["AN/PRC-148",  -116, -50, "ACRE_100CM_VHF_TNC",     59.375, 5000],
    ["AN/PRC-152",  -118, -50, "ACRE_100CM_VHF_TNC",     59.375, 5000],
    ["AN/PRC-117F", -118, -50, "ACRE_123CM_VHF_TNC",     59.375, 20000]
];

GVAR(cellSize) = _logic getVariable ["CellSize", 100];
GVAR(radius) = _logic getVariable ["Radius", 3000];
GVAR(radioIndex) = (_logic getVariable ["Radio", 2]) max 0 min 3;
GVAR(power) = (GVAR(radios) select GVAR(radioIndex)) select 5;
if (isNil QGVAR(height)) then { GVAR(height) = 1.5 };
if (isNil QGVAR(layer)) then { GVAR(layer) = "relay" };
if (isNil QGVAR(clickMode)) then { GVAR(clickMode) = "" };
if (!isNull _logic) then { GVAR(txPos) = AGLToASL ((getPosATL _logic select [0, 2]) + [0]) };   // on the ground below the module

if (!isNil QGVAR(initDone)) exitWith { [] call FUNC(coverageDiary) };
GVAR(initDone) = true;
GVAR(busy) = false;
GVAR(abort) = false;
GVAR(results) = [];
GVAR(cellMarkers) = [];   // marker of each result, same index
GVAR(staticMarkers) = []; // transmitter, receiver, relays
GVAR(pathMarkers) = [];   // connections transmitter -> receiver
GVAR(paths) = [];
GVAR(run) = 0;
GVAR(queue) = [];         // marker operations, a slice per frame (acrex_debug_fnc_coverageQueue)
GVAR(queueIndex) = 0;
GVAR(diaryPage) = "controls";
GVAR(pending) = createHashMap;
GVAR(answers) = createHashMap;

addMissionEventHandler ["MapSingleClick", { _this call FUNC(coverageMapClick) }];
[FUNC(coverageQueue), 0] call CBA_fnc_addPerFrameHandler;
[] call FUNC(coverageDiary);
