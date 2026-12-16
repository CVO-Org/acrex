#include "..\script_component.hpp"

/*
* Author: Zorn
* Shows radios in the slots of a Radio Station Rack, on this machine: calls the function named in the config of its class
* (acrex_racks_showRadio) with [object, slot from 0, radio class or ""] for every slot that has changed.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Radio class per slot, "" for an empty one <ARRAY of STRINGs>
*
* Return Value:
* None
*
* Example:
* [_station, ["ACRE_PRC152"]] call acrex_racks_fnc_showRadios
*
* Public: No
*/

params [["_object", objNull, [objNull]], ["_radios", [], [[]]]];

if (isNull _object) exitWith {};
private _show = missionNamespace getVariable [getText (configOf _object >> QGVAR(showRadio)), {}];
private _shown = _object getVariable [QGVAR(shownRadios), []];
{
    if (_x isNotEqualTo (_shown param [_forEachIndex, "-"])) then { [_object, _forEachIndex, _x] call _show };
} forEach _radios;
_object setVariable [QGVAR(shownRadios), _radios];
