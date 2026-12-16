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

// mode of a slot (public variable acrex_racks_modes of the object, one per slot, changed by the server only). It belongs to the
// slot: it stays when the radio is changed. A housing's config can name fewer (acrex_racks_modes), the first one is the start
#define MODE_OPERATOR           "operator"
#define MODE_RELAY              "relay"
// built-in speaker: volume at the start, and the steps in the menu
#define SPEAKER_VOLUME          0.6
#define SPEAKER_STEPS           [0.2, 0.4, 0.6, 0.8, 1]

// station name: at most this many characters
#define MAX_NAME                20

// which antenna a radio has without an external one (housing config acrex_racks_antenna): its own, as when it is carried,
// or the vehicle antenna of its ACRE2 rack. ACRE2 counts both and takes the better one
#define ANTENNA_RADIO           "radio"
#define ANTENNA_RACK            "rack"

// the external antenna can be this far (metres) from a housing without an entry acrex_racks_reach, as in ACRE2 (sys_gsa ANTENNA_MAXDISTANCE)
#define DEFAULT_REACH           10
// a relay takes the external antenna unless its tip is more than this (m) lower than that of the rack's vehicle antenna: on the same
// ground connecting one always counts, in a ditch or on a floor below it doesn't make the relay worse
#define ANTENNA_TIP_MARGIN      2

// how long connecting waits for a new radio (s): ACRE2 sends its first states after up to 5 s
#define READY_TIMEOUT           8

// mast put on or taken off: the new ground spike comes within this time (s), this close (metres) to the place of the old one
#define MAST_CHANGE_TIME        3
#define MAST_CHANGE_DISTANCE    10

// ACRE2's cable between a radio and a ground spike (sys_core fnc_handleConnectorRope)
#define CABLE_HELPER            "acre_sys_core_connectorHelper"
#define CABLE_ROPE              "acre_sys_core_connectorWire"

// the cable is longer than the distance between its ends, so it hangs down and lies on the ground: by this part of the
// distance, at most CABLE_SLACK_MAX metres (more than that bulges out of the housing when the ground spike is close)
#define CABLE_SLACK             0.35
#define CABLE_SLACK_MAX         1.5
// where the cable's end sits on a housing: this memory point of its model, unless its config names another one
// (acrex_racks_cablePoint)
#define CABLE_POINT             "antenna"
// the helper's middle is this high above the position it is given (metres)
#define CABLE_HELPER_HEIGHT     0.025
// the cable has come to rest after this time (s), then its end is attached to the housing
#define CABLE_SETTLE_TIME       3
// the cables are laid again this long (s) after the last player has joined (acrex_racks_fnc_renewCables), but at the
// latest this long after the first one: a steady stream of players must not hold it off for ever
#define JOIN_DELAY              3
#define JOIN_DELAY_MAX          15
// the cable is laid again when the housing has been moved this far (metres)
#define CABLE_MOVED             0.3

// ACRE2 component type of an antenna (sys_components script_acre_component_defines.hpp)
#define ACRE_COMPONENT_ANTENNA  1

// ACRE2 racks (acrex_racks_fnc_initRacks): seconds until the next try, and the check whether a player's machine is ready;
// works as a condition for ACRE2's rack functions (_this = [player]) and for findIf (_x = player)
#define RACK_INIT_RETRY         5
#define RACKS_READY             { _x getVariable [QGVAR(ready), false] }

// the edit field of the dialog acrex_racks_rename
#define IDC_NAME                7301

// Zeus module (acrex_racks_fnc_moduleEdit): how far from a rack it can be dropped (metres), and its window acrex_racks_edit
#define EDIT_DISTANCE           3
#define IDC_EDIT_TITLE          7311
#define IDC_EDIT_BACKGROUND     7312
#define IDC_EDIT_SLOT           7313
#define EDIT_X                  0.2
#define EDIT_W                  0.6
#define EDIT_ROW                0.05
