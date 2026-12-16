#include "..\script_component.hpp"

/*
* Author: Zorn
* The kinds of radios a housing takes: those of its config, without the ones switched off in 3DEN (attributes.hpp: variables
* acrex_racks_start_allow_<radio class> of the object). Players need the CBA setting for the radio too.
*
* Arguments:
* 0: Housing <OBJECT>
*
* Return Value:
* ACRE2 radio classes, [] for all, [""] for none <ARRAY>
*
* Example:
* [_station] call acrex_racks_fnc_getStartAllowed
*
* Public: No
*/

params ["_object"];

private _fromConfig = getArray (configOf _object >> QGVAR(allowedRadios));
private _all = [_fromConfig, ("true" configClasses (configFile >> QGVAR(radios))) apply { configName _x }] select (_fromConfig isEqualTo []);
private _allowed = _all select { _object getVariable [format [QGVAR(start_allow_%1), _x], true] };

if (_allowed isEqualTo _all) exitWith { _fromConfig };
[_allowed, [""]] select (_allowed isEqualTo [])
