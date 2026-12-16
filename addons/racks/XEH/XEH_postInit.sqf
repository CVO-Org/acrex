#include "..\script_component.hpp"

if (isServer) then {
    [{ [] call FUNC(runJobs) }] call CBA_fnc_addPerFrameHandler;
    [{
        [] call FUNC(checkRacks);
        [] call FUNC(checkConnections);
    }, CHECK_INTERVAL] call CBA_fnc_addPerFrameHandler;
};

if !(hasInterface) exitWith {};

// this player is in the game now, not only loading: the cables have to be laid while the game runs here
// (acrex_racks_fnc_renewCables). Also for a player from the start, who can be slower than the first cable
if (!isServer) then {
    [{ getClientStateNumber > 9 && { !isNull (findDisplay 46) } }, {
        [QGVAR(joined), []] call CBA_fnc_serverEvent;
    }] call CBA_fnc_waitUntilAndExecute;
};

// tells the server that this machine can set up racks: next frame, so ACRE2's event handlers exist, and again for each
// new unit of the player (acrex_racks_fnc_initRacks)
[{
    ["unit", { (_this select 0) setVariable [QGVAR(ready), true, true] }, true] call CBA_fnc_addPlayerEventHandler;
}] call CBA_fnc_execNextFrame;
