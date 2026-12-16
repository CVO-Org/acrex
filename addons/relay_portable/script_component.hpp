#define COMPONENT relay_portable


// This is being used for the Addon's Name and can be "My Addon Template Framework"
#define COMPONENT_BEAUTIFIED Relay - Portable


#include "\zrn\acrex\addons\main\script_mod.hpp"
#include "\zrn\acrex\addons\main\script_macros.hpp"


// seconds to set the relay case up and to pack it up again (ACE progress bar)
#define DEPLOY_TIME             30
#define PACK_TIME               15

// a ground spike this far (metres) from the case can be connected; ACRE2 drops a ground spike connection beyond
// 10 m (sys_gsa ANTENNA_MAXDISTANCE)
#define CONNECT_DISTANCE        10

// the server checks the cases' ground spike connections and cables this often, in seconds
#define CHECK_INTERVAL          1

// how long connecting waits for a new radio (s): ACRE2 sends its first states after up to 5 s
#define READY_TIMEOUT           8

// a ground spike connected this long (s) after the old one was disconnected, with or without mast unlike the old one,
// can come from a mast change (acrex_relay_portable_fnc_handleConnect)
#define MAST_CHANGE_TIME        3

// ACRE2's cable between a radio and a ground spike (sys_core fnc_handleConnectorRope)
#define CABLE_HELPER            "acre_sys_core_connectorHelper"
#define CABLE_ROPE              "acre_sys_core_connectorWire"

// the cable connector on the side of ACRE2's ground spike, from the origin of its model (metres; vhf30108spike.p3d and
// vhf30108.p3d have no memory point for it). The model with mast has the same ground spike on top, MAST_HEIGHT higher
#define CONNECTOR_POS           [-0.097, -0.003, 0.033]
#define MAST_HEIGHT             4.093
// the cable is longer than the distance between its ends, so it hangs down and lies on the ground: by this part of the
// distance, at most CABLE_SLACK_MAX metres (more than that bulges out of the case when the ground spike is close)
#define CABLE_SLACK             0.35
#define CABLE_SLACK_MAX         1.5
// where the cable's end sits on the case: the antenna socket ANT 1, a memory point of the model
#define CABLE_CASE_POINT        "antenna"
// the helper's middle is this high above the position it is given (metres)
#define CABLE_HELPER_HEIGHT     0.025
// the cable has come to rest after this time (s), then its end is attached to the case
#define CABLE_SETTLE_TIME       3
// the cables are laid again this long (s) after the last player has joined (acrex_relay_portable_fnc_renewCables), but at the
// latest this long after the first one: a steady stream of players must not hold it off for ever
#define JOIN_DELAY              3
#define JOIN_DELAY_MAX          15
// the cable is laid again when the case has been moved this far (metres)
#define CABLE_MOVED             0.3

// ACRE2 component type of an antenna (sys_components script_acre_component_defines.hpp)
#define ACRE_COMPONENT_ANTENNA  1

// relay values without a radio; with a radio its power counts, with a ground spike its antenna (acrex_relay_fnc_addRelay)
#define CASE_ANTENNA            "ACRE_243CM_VHF_TNC"
#define CASE_POWER              5000

// the racks of a relay case: one per radio type, the radio picks its rack [rack class, radio class, mount of the model]
// (ACRE2 sys_rack: VRC-103 takes the AN/PRC-117F, VRC-110 the AN/PRC-152, VRC-111 the AN/PRC-148; the mounts are those of
// acrex_housings_radios). A case for one kind of radio has only that rack. Only one radio at a time, in any case
#define CASE_RACKS              [["ACRE_VRC103", "ACRE_PRC117F", "prc117f"], ["ACRE_VRC110", "ACRE_PRC152", "prc152"], ["ACRE_VRC111", "ACRE_PRC148", "prc148"]]
