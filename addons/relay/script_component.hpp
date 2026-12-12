#define COMPONENT relay


// This is being used for the Addon's Name and can be "My Addon Template Framework"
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

// a leg is not sent again while it waits for the extension - only when no answer came after this many seconds
#define LEG_TIMEOUT             10

// a leg value older than this (seconds) is not used: calculated again first
#define LEG_MAX_AGE             2

// a relay further than this (metres) from the transmitter or the receiver is not calculated
#define MAX_LEG_DISTANCE        30000

// the positions of a radio's antennas are looked up again after this many seconds
#define ANTENNA_CACHE_TIME      0.2

// cleanup of the leg and radio caches: every this many seconds, entries unused for CACHE_MAX_AGE
#define CACHE_CLEANUP_INTERVAL  10
#define CACHE_MAX_AGE           30

// relay defaults when nothing else is given (acrex_relay_fnc_addRelay)
// ACRE_643CM_VHF_TNC: the antenna of ACRE2's ground spike antenna with mast (sys_gsa)
#define DEFAULT_ANTENNA         "ACRE_643CM_VHF_TNC"
#define DEFAULT_ANTENNA_HEIGHT  6
#define DEFAULT_POWER           5000
