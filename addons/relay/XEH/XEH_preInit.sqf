#include "..\script_component.hpp"


#include "initSettings.inc.sqf"

// leg id -> [signal in dBm, time of the last request, waiting for the extension, time of the answer,
//            signature (frequency, power, antennas, model ...) and ends (positions, directions) the signal belongs to,
//            seconds it took]
GVAR(legs) = createHashMap;

// time of the last answer to one of our requests: the next one in ACRE2's queue can't have started earlier
GVAR(lastAnswer) = -1;

// the one request for a relay that LOS Simple rejects (REJECTED_*): [leg ID or "" while none is open, time sent, seconds the
// last slow one took, time of its answer, player position when that slow one was sent, player position when the open one
// was sent]
GVAR(rejected) = ["", -1e6, 0, -1e6, [0, 0, 0], [0, 0, 0]];

// radio base class -> [sensitivityMin, sensitivityMax]
GVAR(sensitivity) = createHashMap;

// radio base class -> [lowest, highest frequency a relay forwards over it] (acrex_relay_fnc_getRadioRange)
GVAR(radioRange) = createHashMap;

// radio id -> [time, frequency it is set to] (acrex_relay_fnc_getRadioFrequency)
GVAR(frequencyCache) = createHashMap;

// radio id -> [time, antennas] (acrex_relay_fnc_getAntennas)
GVAR(antennaCache) = createHashMap;

// relay id -> [time, radio IDs of its racks] (acrex_relay_fnc_getRelayRadios)
GVAR(radioCache) = createHashMap;

// "<tx radio>><rx radio>" -> the direct signal (acrex_relay_fnc_getSignal):
// [time of the last request, quality, dBm, frequency/power/antennas/model, positions, seconds it took, waiting for ACRE2]
GVAR(directQuality) = createHashMap;

// "<tx radio>><rx radio>" -> [time, id of the relay in use]
GVAR(relayInUse) = createHashMap;

// "<tx radio>><rx radio>|<relay id>" -> [time]: this relay had no contact
GVAR(noContact) = createHashMap;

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
