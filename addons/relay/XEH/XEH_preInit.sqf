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

// relay chains. The map of this client: [relay ID, relay ID, frequency] -> [signal in dBm, signature (settings, place of
// both relays, power), rejected by LOS Simple and not measured, time, to be asked again]. How: acrex_relay_fnc_checkLinks
GVAR(links) = createHashMap;
GVAR(linkRevision) = 0;                 // goes up with every new value
GVAR(linkRequests) = 0;                 // requests sent to ACRE2's extension, for tests
GVAR(linkFrequencies) = createHashMap;  // frequency -> time somebody needed it
GVAR(linkSettings) = [];                // signal model and its options the map belongs to
GVAR(linkPlaces) = createHashMap;       // [relay ID, kind of radio] -> [position, direction, antenna class, number of the place]
GVAR(linkPlaceCount) = 0;
GVAR(linkMoving) = createHashMap;       // the same key -> [position, direction, antenna class at the last check, its time, links dropped]
GVAR(linkRetried) = 0;                  // time of the last look for links without contact to ask for again
GVAR(linkForwards) = [];                // [frequencies, [[relay ID, [[radio ID, power, key of its place] per frequency, [] when it doesn't forward]], ...]]
GVAR(linkQueue) = [];                   // [[key in links, STAGE_*, signature], ...]
GVAR(linkRejected) = [];                // the same for links that LOS Simple rejects
// when this machine was last asked for the signal of a transmission, and the number of checks so far (acrex_relay_fnc_runNetworkCheck)
GVAR(lastSignalRequest) = -1e6;
GVAR(networkChecks) = 0;
GVAR(linkOpen) = [];                    // [[leg ID, key, STAGE_*, signature, time sent], ...]
GVAR(linkDuration) = 0;                 // seconds the last link request took

// "<tx radio>><rx radio>" -> [time of the last use, relay IDs of the chain in use, time of the last search, quality
// of the weakest section of the strongest way then]
GVAR(chains) = createHashMap;

// [frequency, receiver type, relay IDs, their radios] -> [link revision, links as qualities] (acrex_relay_fnc_getChain)
GVAR(linkQuality) = createHashMap;

// "<tx radio>><rx radio>" -> id of the relay that gave the best signal, "" for the direct path, a list of ids for a chain
// only filled while acrex_relay_trackRelayUse is true (tests, debugging): the signal function runs all the time
GVAR(trackRelayUse) = false;
GVAR(lastRelayUse) = createHashMap;
GVAR(lastSignal) = createHashMap;   // same key -> [quality, dBm, relay ID or list, time], for the debug addon's radio HUD

// a slot or a mode of a Radio Station Rack has changed: asked again (acrex_relay_fnc_getRackRadios)
{
    [_x, {
        params ["_object"];
        private _cache = _object getVariable QGVAR(rackCache);
        if (!isNil "_cache") then { _cache set [1, nil] };
    }] call CBA_fnc_addEventHandler;
} forEach [QEGVAR(racks,modeChanged), QEGVAR(racks,slotChanged)];

// Zeus sets a Radio Station Rack to Simple or Tuned
["relayForwarding", { _this call FUNC(getEditLine) }, { _this call FUNC(setRackForwarding) }] call EFUNC(racks,addEditLine);

// relays are kept by the server; clients send their changes as server events
if (isServer) then {
    GVAR(nextRelayId) = 0;
    [ QGVAR(addRelay),       { _this call FUNC(addRelay) } ]       call CBA_fnc_addEventHandler;
    [ QGVAR(removeRelay),    { _this call FUNC(removeRelay) } ]    call CBA_fnc_addEventHandler;
    [ QGVAR(setRelayActive), { _this call FUNC(setRelayActive) } ] call CBA_fnc_addEventHandler;
    [ QGVAR(updateRelay),    { _this call FUNC(updateRelay) } ]    call CBA_fnc_addEventHandler;
    // mode, radio or name of a Radio Station Rack
    { [ _x, { [_this select 0] call FUNC(followRack) } ] call CBA_fnc_addEventHandler } forEach [QEGVAR(racks,modeChanged), QEGVAR(racks,slotChanged), QEGVAR(racks,nameChanged)];
};
