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

// ACRE2 component type of an antenna (sys_components script_acre_component_defines.hpp)
#define ACRE_COMPONENT_ANTENNA  1

// relay values without a radio; with a radio its power counts, with a ground spike its antenna (acrex_relay_fnc_addRelay)
#define CASE_ANTENNA            "ACRE_243CM_VHF_TNC"
#define CASE_POWER              5000

// the racks of a relay case: one per radio type, the radio picks its rack [rack class, radio class]
// (ACRE2 sys_rack: VRC-103 takes the AN/PRC-117F, VRC-110 the AN/PRC-152, VRC-111 the AN/PRC-148)
#define CASE_RACKS              [["ACRE_VRC103", "ACRE_PRC117F"], ["ACRE_VRC110", "ACRE_PRC152"], ["ACRE_VRC111", "ACRE_PRC148"]]
