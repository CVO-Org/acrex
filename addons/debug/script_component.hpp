#define COMPONENT debug


// This is being used for the Addon's Name and can be "My Addon Template Framework"
#define COMPONENT_BEAUTIFIED Debug


#include "\zrn\acrex\addons\main\script_mod.hpp"
#include "\zrn\acrex\addons\main\script_macros.hpp"


// coverage map: extension requests without an answer at the same time
#define COVERAGE_PENDING        256
// in multiplayer: the extension has one queue, shared with ACRE2's own signals of the people talking
#define COVERAGE_PENDING_MP     16

// coverage map: no answer for this many seconds - the missing requests are sent again (at most COVERAGE_RETRIES times)
#define COVERAGE_RETRY_AFTER    3
#define COVERAGE_RETRIES        3

// coverage map: more squares than this are refused (a 25 m grid on Altis would be 1.4 million)
#define COVERAGE_MAX_CELLS      30000

// ACRE2 treats signal values below this as no signal (sys_signal fnc_handleSignalReturn)
#define SIGNAL_MIN_VALID        -500

// coverage map and connections: quality of a path whose answer never came
#define QUALITY_UNKNOWN         -1
// connections: quality of a leg that ACRE2's multipath model isn't asked for, because LOS Simple finds no contact there
#define QUALITY_SKIPPED         -2

// coverage map: marker operations (delete, recolour) per frame, so a large map doesn't freeze the game
#define QUEUE_PER_FRAME         300

// coverage map: alpha of a coloured square
#define CELL_ALPHA              0.5

// connections: requests without an answer at the same time. The extension works on one request after the other, also on the
// ones of the people talking, so there must never be many in front of those
#define PATHS_OPEN              4
// connections: no answer for this many seconds - no further requests, what is missing is unknown
#define PATH_TIMEOUT            30
// connections: values of acre_sys_signal_signalModel, and the signal below which a link between two relays counts as none
// (MULTIPATH_MODEL, ESTIMATE_MODEL and LEG_DEAD of the relay addon)
#define PATH_MULTIPATH_MODEL    2
#define PATH_ESTIMATE_MODEL     1
#define PATH_DEAD               -120

// connections: the limits of the relay addon, the same values as MAX_LEG_DISTANCE, CHAIN_ENDS and DIRECT_GOOD in its
// script_component.hpp, so that "used" is what it really takes
#define PATH_MAX_LEG            30000
#define PATH_CHAIN_ENDS         8
#define PATH_DIRECT_GOOD        0.99

// connections: at most this many are drawn on the map (all of them are listed in the diary)
#define PATHS_DRAWN             6

// diary colours
#define DIARY_TITLE             "#ffffff"
#define DIARY_HEAD              "#8fc1e8"
#define DIARY_DIM               "#9a9a9a"
#define DIARY_VALUE             "#ffffff"
#define DIARY_ON                "#ffb84d"

// radio HUD
#define HUD_INTERVAL            0.25
#define HUD_SHARE_INTERVAL      0.5
#define HUD_MAX_ROWS            12
