#include "..\script_component.hpp"

/*
* Author: Zorn
* Looks up an object in the list of known towers (config acrex_relay_towers_towers) by its model.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* Config entry of the tower, configNull if it isn't listed <CONFIG>
*
* Example:
* [cursorObject] call acrex_relay_towers_fnc_getTowerConfig
*
* Public: Yes
*/

params [["_object", objNull, [objNull]]];

if (isNull _object) exitWith { configNull };

if (isNil QGVAR(towerModels)) then {
    GVAR(towerModels) = createHashMap;
    {
        GVAR(towerModels) set [toLowerANSI getText (_x >> "model"), _x];
    } forEach ("getText (_x >> 'model') != ''" configClasses (configFile >> QGVAR(towers)));
};

GVAR(towerModels) getOrDefault [toLowerANSI (getModelInfo _object select 0), configNull]
