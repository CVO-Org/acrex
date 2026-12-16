#include "..\script_component.hpp"

if (isServer) then {
    [{ [] call FUNC(runJobs) }] call CBA_fnc_addPerFrameHandler;
    [{ [] call FUNC(checkRacks) }, CHECK_INTERVAL] call CBA_fnc_addPerFrameHandler;
};

if !(hasInterface) exitWith {};

// tells the server that this machine can set up racks: next frame, so ACRE2's event handlers exist, and again for each
// new unit of the player (acrex_racks_fnc_initRacks)
[{
    ["unit", { (_this select 0) setVariable [QGVAR(ready), true, true] }, true] call CBA_fnc_addPlayerEventHandler;
}] call CBA_fnc_execNextFrame;
