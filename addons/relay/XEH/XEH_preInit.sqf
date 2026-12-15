#include "..\script_component.hpp"


#include "initSettings.inc.sqf"

// leg id -> [signal in dBm, time of the last request, waiting for the extension, time of the answer, [frequency, power] of the answer]
GVAR(legs) = createHashMap;

// radio base class -> [sensitivityMin, sensitivityMax]
GVAR(sensitivity) = createHashMap;

// radio id -> [time, antennas] (acrex_relay_fnc_getAntennas)
GVAR(antennaCache) = createHashMap;

// relay id -> [time, radio IDs of its racks] (acrex_relay_fnc_getRelayRadios)
GVAR(radioCache) = createHashMap;

// "<tx radio>><rx radio>" -> id of the relay that gave the best signal, "" for the direct path
// only filled while acrex_relay_trackRelayUse is true (tests, debugging): the signal function runs all the time
GVAR(trackRelayUse) = false;
GVAR(lastRelayUse) = createHashMap;
GVAR(lastSignal) = createHashMap;   // same key -> [quality, dBm, relay ID, time], for the debug addon's radio HUD

// relays are kept by the server; clients send their changes as server events
if (isServer) then {
    GVAR(nextRelayId) = 0;
    [ QGVAR(addRelay),       { _this call FUNC(addRelay) } ]       call CBA_fnc_addEventHandler;
    [ QGVAR(removeRelay),    { _this call FUNC(removeRelay) } ]    call CBA_fnc_addEventHandler;
    [ QGVAR(setRelayActive), { _this call FUNC(setRelayActive) } ] call CBA_fnc_addEventHandler;
    [ QGVAR(updateRelay),    { _this call FUNC(updateRelay) } ]    call CBA_fnc_addEventHandler;
};
