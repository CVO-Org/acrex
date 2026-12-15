#define COMPONENT relay_towers


// This is being used for the Addon's Name and can be "My Addon Template Framework"
#define COMPONENT_BEAUTIFIED Relay Towers


#include "\zrn\acrex\addons\main\script_mod.hpp"
#include "\zrn\acrex\addons\main\script_macros.hpp"


// the server looks this often whether the towers still stand, in seconds
#define TOWER_CHECK_INTERVAL    2

// a tower of the terrain is found again within this distance, in metres: the game can drop and reload terrain objects
#define TOWER_SAME_PLACE        1
