#include "..\script_component.hpp"

// what counts is the value at mission start
[ QSET(boxes), "LIST", [LSTRING(set_boxes), LSTRING(set_boxes_desc)], [LSTRING(set_cat_main)],
    [[BOXES_ALL, BOXES_PLACED, BOXES_NONE], [LSTRING(set_boxes_all), LSTRING(set_boxes_placed), LSTRING(set_boxes_none)], 0], 1, {}, true
] call CBA_fnc_addSetting;

// sockets of the box, one setting per tower of the list, also those of other mods. The list has the value it starts with
{
    private _class = getText (_x >> "className");
    private _name = getText (configFile >> "CfgVehicles" >> _class >> "displayName");
    [ format [QSET(racks_%1), configName _x], "SLIDER",
        [format ["%1 (%2)", [_name, _class] select (_name isEqualTo ""), configName _x], LSTRING(set_racks_desc)],
        [LSTRING(set_cat_main), LSTRING(set_cat_racks)],
        [1, MAX_RACKS, (1 max getNumber (_x >> "racks")) min MAX_RACKS, 0], 1, {}, true
    ] call CBA_fnc_addSetting;
} forEach ("getText (_x >> 'model') != ''" configClasses (configFile >> QGVAR(towers)));

if (!isServer) exitWith {};

// [tower, box, tower is part of the terrain, position ASL, model]
GVAR(boxes) = [];
// the search of the map while it runs, [] otherwise (acrex_relay_towers_fnc_placeBoxes)
GVAR(search) = [];
["CBA_settingsInitialized", {
    // the objects of the mission are all there one frame later
    [{
        [SET(boxes)] call FUNC(placeBoxes);
        [{ [] call FUNC(checkBoxes) }, TOWER_CHECK_INTERVAL] call CBA_fnc_addPerFrameHandler;
    }] call CBA_fnc_execNextFrame;
}] call CBA_fnc_addEventHandler;
