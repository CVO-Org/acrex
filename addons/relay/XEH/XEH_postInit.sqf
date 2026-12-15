#include "..\script_component.hpp"

// the list of relays, sent to every client (also to players joining later)
if (isServer && { isNil QGVAR(relays) }) then {
    missionNamespace setVariable [ QGVAR(relays), [], true ];
};

if (isServer) then {
    [{ call FUNC(checkRelays) }, RELAY_CHECK_INTERVAL] call CBA_fnc_addPerFrameHandler;
};

if (isServer) then {
    [QGVAR(rackRadiosMissing), {
        params ["_object", "_found", "_wanted"];
        WARNING_3("%1: only %2 of %3 relay racks have a radio",_object,_found,_wanted);
    }] call CBA_fnc_addEventHandler;
};

if !(hasInterface) exitWith {};

// the server asks one player's machine: a dedicated server doesn't know the radios (acrex_relay_fnc_fillRacks)
[QGVAR(checkRackRadios), {
    params ["_object", "_wanted"];
    [_object] call FUNC(setRackChannels);
    private _found = { "_id_" in ([_x] call acre_sys_rack_fnc_getMountedRadio) } count ([_object] call acre_sys_rack_fnc_getVehicleRacks);
    if (_found < _wanted) then { [QGVAR(rackRadiosMissing), [_object, _found, _wanted]] call CBA_fnc_serverEvent };
}] call CBA_fnc_addEventHandler;

// the server has added racks: their radios get the starting channels as soon as they are there
[QGVAR(setRackChannels), {
    [{ isNull (_this select 0) || { _this call FUNC(setRackChannels) } }, {}, _this, RACK_CHECK_TIME] call CBA_fnc_waitUntilAndExecute;
}] call CBA_fnc_addEventHandler;

call FUNC(registerSignalFunc);

// tells the server that this machine can set up racks: next frame, so ACRE2's event handlers exist, and again for each
// new unit of the player (acrex_relay_fnc_initRacks)
[{
    ["unit", { (_this select 0) setVariable [QGVAR(racksReady), true, true] }, true] call CBA_fnc_addPlayerEventHandler;
}] call CBA_fnc_execNextFrame;

// relay chains: the map of which relay reaches which
[{ call FUNC(checkLinks) }, LINK_CHECK_INTERVAL] call CBA_fnc_addPerFrameHandler;
[{ call FUNC(sendLinks) }] call CBA_fnc_addPerFrameHandler;

// drop cache entries nobody asked for in a while
[{
    private _now = diag_tickTime;
    private _oldLegs = (keys GVAR(legs)) select { _now - ((GVAR(legs) get _x) select 1) > CACHE_MAX_AGE };
    { GVAR(legs) deleteAt _x } forEach _oldLegs;
    {
        private _cache = _x;
        private _old = (keys _cache) select { _now - ((_cache get _x) select 0) > CACHE_MAX_AGE };
        { _cache deleteAt _x } forEach _old;
    } forEach [GVAR(antennaCache), GVAR(radioCache), GVAR(frequencyCache), GVAR(directQuality), GVAR(relayInUse), GVAR(noContact), GVAR(chains)];
    if (count GVAR(linkQuality) > 50) then { GVAR(linkQuality) = createHashMap; };
    if (count GVAR(lastRelayUse) > 500) then { GVAR(lastRelayUse) = createHashMap; };
    if (count GVAR(lastSignal) > 500) then { GVAR(lastSignal) = createHashMap; };
}, CACHE_CLEANUP_INTERVAL] call CBA_fnc_addPerFrameHandler;
