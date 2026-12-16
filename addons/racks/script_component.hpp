#define COMPONENT racks

#define COMPONENT_BEAUTIFIED Racks


#include "\zrn\acrex\addons\main\script_mod.hpp"
#include "\zrn\acrex\addons\main\script_macros.hpp"


// a slot of a Radio Station Rack (public variable acrex_racks_slots of the object, changed by the server only):
// [radio ID or "", ID of its ACRE2 rack or "", state]
#define SLOT_RADIO              0
#define SLOT_RACK               1
#define SLOT_STATE              2

// EMPTY and MOUNTED stay until somebody does something, the other two end by themselves (acrex_racks_fnc_runJobs)
#define STATE_EMPTY             0
#define STATE_MOUNTING          1
#define STATE_MOUNTED           2
#define STATE_TAKING            3

// steps of a mounting. Who has the radio: the player up to and including STEP_RELEASE, then the server
#define STEP_WAIT               0   // another rack is being added to the object, or no player is there to add one
#define STEP_RACK               1   // ACRE2 adds the rack
#define STEP_RELEASE            2   // the player's machine has to take the radio out of the inventory
#define STEP_ID                 3   // a radio at mission start: ACRE2 gives it its ID
// the only step of taking a radio out: the rack goes away
#define STEP_REMOVE             4

// seconds until a step counts as failed. A player waits for a rack at most WAIT + RACK seconds
#define TIMEOUT_WAIT            8
#define TIMEOUT_RACK            8
#define TIMEOUT_RELEASE         8
#define TIMEOUT_ID              20
// a radio at mission start is tried this many times
#define START_TRIES             5
// the empty rack stays this long, so that every machine knows it is empty before it goes
#define REMOVE_DELAY            0.5

// a player is gone (dead, left): what their machine has sent last is there after this many seconds
#define GONE_TIME               2

// the server compares its slots with ACRE2's racks this often, in seconds
#define CHECK_INTERVAL          1
// a mounted radio has to be missing in this many checks in a row before its slot is given up: one wrong reading must not
// cost a radio
#define CHECK_MISSES            3

// how far (metres) a player can be from a rack. ACRE2 lets players on foot use racks up to 10 m away
// (sys_rack MAX_EXTERNAL_RACK_DISTANCE); the server allows a bit more, a moving player's position is always a bit old
#define REACH                   10
#define REACH_SERVER            15

#define MAX_SLOTS               5

// which antenna a radio has without an external one (housing config acrex_racks_antenna): its own, as when it is carried,
// or the vehicle antenna of its ACRE2 rack. ACRE2 counts both and takes the better one
#define ANTENNA_RADIO           "radio"
#define ANTENNA_RACK            "rack"

// ACRE2 component type of an antenna (sys_components script_acre_component_defines.hpp)
#define ACRE_COMPONENT_ANTENNA  1

// ACRE2 racks (acrex_racks_fnc_initRacks): seconds until the next try, and the check whether a player's machine is ready;
// works as a condition for ACRE2's rack functions (_this = [player]) and for findIf (_x = player)
#define RACK_INIT_RETRY         5
#define RACKS_READY             { _x getVariable [QGVAR(ready), false] }
