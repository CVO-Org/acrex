#include "..\script_component.hpp"

/*
* Author: Zorn
* Init of a housing that is a Radio Station Rack by its config (CBA InitPost, every machine; works on the server only), with what the 3DEN
* attributes have set (attributes.hpp): variables acrex_racks_start_<name> of the object.
*
* Arguments:
* 0: Housing <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_station] call acrex_racks_fnc_initHousing
*
* Public: No
*/

params ["_object"];

if (!isServer || { is3DEN }) exitWith {};

// the attributes are set in the same frame as the object is created
[{
    params ["_object"];
    if (isNull _object) exitWith {};

    private _count = _object getVariable [QGVAR(start_slots), getNumber (configOf _object >> QGVAR(slots))];
    private _radios = [];
    private _modes = [];
    private _speakers = [];
    for "_slot" from 1 to _count do {
        _radios pushBack [_object getVariable [format [QGVAR(start_radio%1), _slot], ""], _object getVariable [format [QGVAR(start_channel%1), _slot], 1]];
        _modes pushBack (_object getVariable [format [QGVAR(start_mode%1), _slot], ""]);
        _speakers pushBack [_object getVariable [format [QGVAR(start_speaker%1), _slot], false], _object getVariable [format [QGVAR(start_volume%1), _slot], SPEAKER_VOLUME]];
    };
    [_object, [
        ["slots",  _count],
        ["allowedRadios", [_object] call FUNC(getStartAllowed)],
        ["modes",  _modes],
        ["speakers", _speakers],
        ["name",   _object getVariable [QGVAR(start_name), ""]],
        ["preset", _object getVariable [QGVAR(start_preset), ""]]
    ]] call FUNC(initRack);
    [_object, _radios, _object getVariable [QGVAR(start_connect), false]] call FUNC(fillRack);
}, [_object]] call CBA_fnc_execNextFrame;
