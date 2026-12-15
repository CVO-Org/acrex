#include "..\script_component.hpp"

// the list of relays, sent to every client (also to players joining later)
if (isServer && { isNil QGVAR(relays) }) then {
    missionNamespace setVariable [ QGVAR(relays), [], true ];
};

if (isServer) then {
    [{ call FUNC(checkRelays) }, RELAY_CHECK_INTERVAL] call CBA_fnc_addPerFrameHandler;
};

if !(hasInterface) exitWith {};

call FUNC(registerSignalFunc);

// tells the server that this machine can set up racks: next frame, so ACRE2's event handlers exist, and again for each
// new unit of the player (acrex_relay_fnc_initRacks)
[{
    ["unit", { (_this select 0) setVariable [QGVAR(racksReady), true, true] }, true] call CBA_fnc_addPlayerEventHandler;
}] call CBA_fnc_execNextFrame;

// drop cache entries nobody asked for in a while
[{
    private _now = diag_tickTime;
    private _oldLegs = (keys GVAR(legs)) select { _now - ((GVAR(legs) get _x) select 1) > CACHE_MAX_AGE };
    { GVAR(legs) deleteAt _x } forEach _oldLegs;
    {
        private _cache = _x;
        private _old = (keys _cache) select { _now - ((_cache get _x) select 0) > CACHE_MAX_AGE };
        { _cache deleteAt _x } forEach _old;
    } forEach [GVAR(antennaCache), GVAR(radioCache), GVAR(directQuality), GVAR(relayInUse), GVAR(noContact)];
    if (count GVAR(lastRelayUse) > 500) then { GVAR(lastRelayUse) = createHashMap; };
    if (count GVAR(lastSignal) > 500) then { GVAR(lastSignal) = createHashMap; };
}, CACHE_CLEANUP_INTERVAL] call CBA_fnc_addPerFrameHandler;
