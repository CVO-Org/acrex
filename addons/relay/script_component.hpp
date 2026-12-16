#define COMPONENT relay

#define COMPONENT_BEAUTIFIED Relay


#include "\zrn\acrex\addons\main\script_mod.hpp"
#include "\zrn\acrex\addons\main\script_macros.hpp"


// ACRE2 signal value meaning "still calculating, check again next tick" (sys_signal)
#define SIGNAL_PENDING          -992

// ACRE2 treats signal values below this as no signal (sys_signal fnc_handleSignalReturn)
#define SIGNAL_MIN_VALID        -500

// a leg (transmitter -> relay or relay -> receiver) is calculated again at most this often, in seconds
// ACRE2 asks for a radio pair every 0.2 s while someone transmits
#define LEG_INTERVAL            0.2

// a leg whose ends haven't moved keeps its value this long (seconds) before it is calculated again. Moved: further than
// LEG_MOVED (metres), or turned (cosine of the angle). Each request that changes the transmitter's position makes
// ACRE2's extension add hills to a list it never clears, and relays are transmitters too - so ask rarely
#define LEG_REFRESH             20
#define LEG_MOVED               5
#define LEG_TURNED              0.9

// a leg is not sent again while it waits for the extension - only when no answer came after this many seconds
#define LEG_TIMEOUT             30

// a leg value is used until the next answer is there - but not when it is older than this (seconds), or when one end is
// further than LEG_MAX_MOVE (metres) from where it was calculated (teleport, a fast vehicle between two transmissions)
#define LEG_MAX_AGE             180
#define LEG_MAX_MOVE            500

// a relay further than this (metres) from the transmitter or the receiver is not calculated
#define MAX_LEG_DISTANCE        30000

// ACRE2's multipath model gets slower with every change of the transmitter's position, on paths without reflections: about
// 30 ms per change, 11 s after 400 (measured, Altis). So with that model the fast one, LOS Simple (about 1 ms), is asked
// first which relays and which direct paths are worth asking for
#define MULTIPATH_MODEL         2
#define ESTIMATE_MODEL          1

// a request that took longer than this (seconds) was a slow one
#define SLOW_REQUEST            0.25

// a leg weaker than this (dBm, below every radio's sensitivity) is dead: after a slow answer it is asked again only after
// this many times as long as it took, not moved and moved, at most these seconds
#define LEG_DEAD                -120
#define LEG_DEAD_REFRESH        10
#define LEG_DEAD_MOVED          3
#define LEG_DEAD_REFRESH_MAX    120
#define LEG_DEAD_MOVED_MAX      30

// legs of a relay that LOS Simple finds no contact for can take many seconds (14 s measured), and every other signal waits,
// also that of a teammate close by. So at most one such request on this machine at a time, and when one took longer than
// REJECTED_SLOW (seconds) for nothing, the next one waits REJECTED_PAUSE times as long as it took - REJECTED_PAUSE_MOVED
// times once the player has moved DIRECT_MOVED metres. REJECTED_TIMEOUT only for an answer that never comes
#define REJECTED_SLOW           1
#define REJECTED_PAUSE          10
#define REJECTED_PAUSE_MOVED    3
#define REJECTED_TIMEOUT        120

// how acrex_relay_fnc_calcLeg may ask: always, only as the one rejected request, or not at all (last value only)
#define ASK_ALWAYS              0
#define ASK_REJECTED            1
#define ASK_NEVER               2

// at most this many relays are calculated per radio pair: the one in use, then the shortest way over the relay
#define MAX_RELAYS              3

// a relay without contact makes room for the next ones for this many seconds. 0: never more than the first MAX_RELAYS
#define NO_CONTACT_TIME         10

// direct quality from which no relay is asked
#define DIRECT_GOOD             0.99

// radios closer than this (metres) probably hear each other directly: the direct signal is asked for before the relays
#define DIRECT_FIRST_DISTANCE   2000

// while a relay carries the contact and the direct signal was too weak, the direct signal is asked for less often: behind
// hills ACRE2 can need seconds for it, and every other signal waits. Every DIRECT_RETRY_FACTOR times as long as the last
// one took, within these limits (seconds). Sooner when an end has moved DIRECT_MOVED metres or the frequency, power,
// antenna or signal model is another one - but never without a pause, or a moving vehicle would fill the queue
#define DIRECT_RETRY_FACTOR     10
#define DIRECT_RETRY_MIN        10
#define DIRECT_RETRY_MAX        30
#define DIRECT_MOVED            50
#define DIRECT_CHANGED_FACTOR   3
#define DIRECT_CHANGED_MIN      2
// LOS Simple expects no direct signal, but there can be one, better than a relay with its loss. It is asked for only while a relay carries
// the contact, and again only after such a move or change, after a pause of DIRECT_RETRY_FACTOR times as long as the last one took, at
// least DIRECT_RETRY_MIN and at most DIRECT_HIDDEN_MAX seconds. Every other signal waits meanwhile, so the kept legs have to last
// (LEG_MAX_MOVE): not while a radio moves further than DIRECT_HIDDEN_MOVE metres in that time, taken as at least DIRECT_HIDDEN_TIME
// seconds (14 s were measured)
#define DIRECT_HIDDEN_MAX       120
#define DIRECT_HIDDEN_TIME      15
#define DIRECT_HIDDEN_MOVE      400

// what a relay forwards (setting "mode", 3DEN attribute acrex_relay_mode): everything in the frequency range of its radios,
// or only the frequency each radio is set to
#define MODE_SIMPLE             "simple"
#define MODE_TUNED              "tuned"

// two frequencies are the same up to this difference (MHz); ACRE2's radios have steps of at least 5 kHz
#define FREQUENCY_MATCH         0.001
// the upper end of "every frequency" (MHz): a relay without a radio, a radio that isn't in acrex_relay_radios
#define FREQUENCY_ANY           1e6
// the frequency a relay radio is set to is looked up again after this many seconds
#define FREQUENCY_CACHE_TIME    0.5

// the positions of a radio's antennas are looked up again after this many seconds
#define ANTENNA_CACHE_TIME      0.2

// whether a relay stands in a Radio Station Rack: that one is its own rack object, a tower has a terminal. Looked at for every relay of
// every signal request, so the call comes last
#define IS_RACK(RELAY,RACK)     ((RELAY get "object") isEqualTo RACK && { [RACK] call EFUNC(racks,isRack) })

// seconds the answer of a Radio Station Rack is kept, the shortest time between two questions whatever changes, and how far (m) the rack
// or its external antenna can be moved until it is asked again before that (acrex_relay_fnc_getRackRadios)
#define RACK_CACHE_TIME         1
#define RACK_CACHE_MIN          0.2
#define RACK_CACHE_MOVED        1

// cleanup of the leg and radio caches: every this many seconds, entries unused for CACHE_MAX_AGE
#define CACHE_CLEANUP_INTERVAL  10
#define CACHE_MAX_AGE           200

// the server looks for deleted, destroyed and moved relays this often, in seconds (acrex_relay_fnc_checkRelays)
#define RELAY_CHECK_INTERVAL    1

// relay chains (setting "Relays per transmission", more than 1): each client keeps a map of which relay reaches which
// (acrex_relay_fnc_checkLinks, acrex_relay_fnc_sendLinks). How often it looks for changed relays, in seconds
#define CHAINS_ON               (SET(enabled) && { round SET(maxRelays) > 1 })
#define LINK_CHECK_INTERVAL     1

// at most this many link requests wait in ACRE2's queue at a time, and only one after an answer that took longer than
// LINK_SLOW (seconds): calls that are going on use the same queue
#define LINKS_OPEN              4
#define LINK_SLOW               0.05

// what a link request asks for: with the multipath model first LOS Simple (STAGE_ESTIMATE), then the real model. Links
// that LOS Simple rejects are only asked for while nobody transmits (STAGE_REJECTED)
#define STAGE_ESTIMATE          0
#define STAGE_REAL              1
#define STAGE_REJECTED          2

// a link without contact is asked for again after this many seconds, while nobody transmits. The same pause for links that
// LOS Simple rejects after a slow request for nothing (REJECTED_SLOW)
#define LINK_RETRY              600

// a relay is at rest when it has moved at most this far (metres) since the last check: only then its links are calculated
#define LINK_REST               0.5

// no signal, as ACRE2 reports it for a path without any
#define SIGNAL_NONE             -999

// links are kept for a frequency nobody has asked for in this many seconds. Calculated before anyone asks: only for
// the player's radios up to LINK_PREPARE_MAX (MHz) - not for the AN/PRC-343 (2400 MHz)
#define LINK_KEEP               600
#define LINK_PREPARE_MAX        600

// "Check relay" on a relay without a radio, when this player has no radio either (MHz)
#define LINK_DEFAULT_FREQUENCY  60

// a chain starts and ends at one of this many relays: those closest to the transmitter, and to the receiver
#define CHAIN_ENDS              8

// a chain that carries a call is looked for again after this many seconds, sooner when it breaks
#define CHAIN_PLAN_INTERVAL     1

// a leg value counts in the search for a chain for this many seconds, then the estimate of the fast model counts again:
// a path that was worse before gets another try
#define CHAIN_FRESH             30

// "Check relay": shows both directions of a link when they differ by this much (dB) or more
#define LINK_DIFFERENCE         5

// "Check relay": seconds per step (acrex_relay_fnc_checkRelay)
#define CHECK_STEP_TIME         1.5
// the checks at a Radio Station Rack (acrex_relay_fnc_checkStation): who may use them (settings), the shortest time of one, when a
// network check gives up, its requests to ACRE2 at a time, quality from which a signal is called good
#define CHECK_EVERYONE          0
#define CHECK_HACKERS           1
#define CHECK_NOBODY            2
#define CHECK_STATION_TIME      3
#define NETWORK_CHECK_TIME      20
#define NETWORK_CHECK_OPEN      4
#define QUALITY_GOOD            0.5

// relay defaults when nothing else is given (acrex_relay_fnc_addRelay)
// ACRE_643CM_VHF_TNC: the antenna of ACRE2's ground spike antenna with mast (sys_gsa)
#define DEFAULT_ANTENNA         "ACRE_643CM_VHF_TNC"
// 6 m: about that mast's height. The relay towers set their own height (acrex_relay_antennaHeight in CfgVehicles.hpp)
#define DEFAULT_ANTENNA_HEIGHT  6
#define DEFAULT_POWER           5000

// whether a player's machine is ready to add ACRE2 racks (acrex_racks_fnc_initRacks); works as a condition for ACRE2's rack
// functions (_this = [player]) and for findIf (_x = player)
// the racks are there this many seconds after adding them, or they are added again, so often (acrex_relay_fnc_fillRacks).
// Long on purpose: a rack that comes back late bothers nobody, a second one would stay
#define RACK_CHECK_TIME         20
#define RACK_TRIES              5
#define RACKS_READY             { _x getVariable [QEGVAR(racks,ready), false] }
