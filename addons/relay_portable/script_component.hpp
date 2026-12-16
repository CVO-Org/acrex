#define COMPONENT relay_portable


// This is being used for the Addon's Name and can be "My Addon Template Framework"
#define COMPONENT_BEAUTIFIED Relay - Portable


#include "\zrn\acrex\addons\main\script_mod.hpp"
#include "\zrn\acrex\addons\main\script_macros.hpp"


// seconds to set the relay case up and to pack it up again (ACE progress bar)
#define DEPLOY_TIME             30
#define PACK_TIME               15

// relay values without a radio; with a radio its power counts, with a ground spike its antenna (acrex_relay_fnc_addRelay)
#define CASE_ANTENNA            "ACRE_243CM_VHF_TNC"
#define CASE_POWER              5000
