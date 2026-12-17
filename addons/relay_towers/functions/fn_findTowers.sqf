#include "..\script_component.hpp"

/*
* Author: Zorn
* The standing towers of the list: those placed in the mission, or those of one part of the terrain, which the map marks as
* transmitters. Without the relay towers of this mod, which have their own radios, and without hidden ones. Server only.
*
* Arguments:
* 0: Middle of the part [x, y], [] for the placed ones <ARRAY> (default: [])
* 1: Radius in metres <NUMBER> (default: 0)
*
* Return Value:
* Towers <ARRAY>
*
* Example:
* [[512, 512], 725] call acrex_relay_towers_fnc_findTowers
*
* Public: No
*/

params [["_middle", []], ["_radius", 0]];

private _objects = [];
if (_middle isEqualTo []) then {
    { _objects append (allMissionObjects getText (_x >> "className")) } forEach ("getText (_x >> 'className') != ''" configClasses (configFile >> QGVAR(towers)));
} else {
    _objects = nearestTerrainObjects [_middle, ["TRANSMITTER"], _radius, false, true];
};

(_objects arrayIntersect _objects) select {
    alive _x
    && { !isObjectHidden _x }
    && { !isNull ([_x] call FUNC(getTowerConfig)) }
    && { getNumber (configOf _x >> QEGVAR(relay,isRelay)) == 0 }
}
