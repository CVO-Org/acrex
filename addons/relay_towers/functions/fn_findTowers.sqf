#include "..\script_component.hpp"

/*
* Author: Zorn
* All standing towers of the list: those of the terrain, which the map marks as transmitters, and those placed in 3DEN. Without the relay
* towers of this mod, which have their own radios, and without hidden ones. Server only, once per mission.
*
* Arguments:
* 0: With those of the terrain <BOOL>
*
* Return Value:
* Towers <ARRAY>
*
* Example:
* [true] call acrex_relay_towers_fnc_findTowers
*
* Public: No
*/

params ["_withTerrain"];

private _objects = [];
{ _objects append (allMissionObjects getText (_x >> "className")) } forEach ("getText (_x >> 'className') != ''" configClasses (configFile >> QGVAR(towers)));
if (_withTerrain) then {
    // only this kind: looking at every object of a large map would take seconds
    _objects append (nearestTerrainObjects [[worldSize / 2, worldSize / 2], ["TRANSMITTER"], worldSize / sqrt 2, false, true]);
};

(_objects arrayIntersect _objects) select {
    alive _x
    && { !isObjectHidden _x }
    && { !isNull ([_x] call FUNC(getTowerConfig)) }
    && { getNumber (configOf _x >> QEGVAR(relay,isRelay)) == 0 }
}
