#define COMPONENT relay_towers

#define COMPONENT_BEAUTIFIED Relay Towers


#include "\zrn\acrex\addons\main\script_mod.hpp"
#include "\zrn\acrex\addons\main\script_macros.hpp"


// which towers get a connector box (setting acrex_relay_towers_set_boxes)
#define BOXES_ALL               0
#define BOXES_PLACED            1
#define BOXES_NONE              2

// sockets in the model of the box
#define MAX_RACKS               6

// the server looks this often whether the towers still stand, in seconds
#define TOWER_CHECK_INTERVAL    2
// a tower of the terrain is found again within this distance, in metres: the game can drop and reload terrain objects
#define TOWER_SAME_PLACE        1

// the map is searched in squares of this size (metres), one per frame: all at once took 4.6 s on Altis
#define SEARCH_SQUARE           1024

// the box stands this far (metres) outside the tower's own size, and needs this much free room around it
#define BOX_GAP                 0.5
#define BOX_ROOM                0.4
