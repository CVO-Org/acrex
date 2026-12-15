#include "..\script_component.hpp"

// looks of a cabinet placed by the server, also sent to players joining later
[QGVAR(dress), { _this call FUNC(dressCabinet) }] call CBA_fnc_addEventHandler;

// result of a module for the mission maker and Zeus
[QGVAR(report), { _this call FUNC(report) }] call CBA_fnc_addEventHandler;

if (isServer) then {
    // [tower, cabinet, tower is part of the terrain, position ASL, model]
    GVAR(placed) = [];
    [{ call FUNC(checkTowers) }, TOWER_CHECK_INTERVAL] call CBA_fnc_addPerFrameHandler;
};
