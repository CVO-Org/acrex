#include "..\script_component.hpp"

// this player is in the game now, not only loading: the cables have to be laid while the game runs here
// (acrex_relay_portable_fnc_renewCables). Also for a player from the start, who can be slower than the first cable
if (hasInterface && { !isServer }) then {
    [{ getClientStateNumber > 9 && { !isNull (findDisplay 46) } }, {
        [ QGVAR(joined), [] ] call CBA_fnc_serverEvent;
    }] call CBA_fnc_waitUntilAndExecute;
};

if !(isServer) exitWith {};

[{ [] call FUNC(checkCases) }, CHECK_INTERVAL] call CBA_fnc_addPerFrameHandler;
