#include "..\script_component.hpp"

if !(isServer) exitWith {};

[{ [] call FUNC(checkCases) }, CHECK_INTERVAL] call CBA_fnc_addPerFrameHandler;
