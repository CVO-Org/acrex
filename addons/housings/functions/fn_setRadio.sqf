#include "..\script_component.hpp"

/*
* Author: Zorn
* Shows a radio in a slot of a housing, or an empty slot: the fitting mount, and the radio's model in it. That is the
* in-game radio's own model, or a placeholder where it has none that fits (acrex_housings_radios in the config).
* Only the looks; no ACRE2 rack and no radio item yet.
* A slot above the cabinet's size shows nothing, its radio is kept for when the cabinet gets bigger (acrex_housings_fnc_setRacks).
* Local effect: the 3DEN attributes run it on every machine.
*
* Arguments:
* 0: Housing <OBJECT>
* 1: Slot, counted from 1 <NUMBER>
* 2: Radio <STRING> (default: "") - "" for an empty slot, else one of the slot's radios (acrex_housings_slots[]):
*    "prc77", "prc117f", "sem70", "prc152", "prc148"
*
* Return Value:
* The radio's model, objNull for an empty slot <OBJECT>
*
* Example:
* [cursorObject, 1, "prc117f"] call acrex_housings_fnc_setRadio
*
* Public: Yes
*/

params [["_housing", objNull, [objNull]], ["_slot", 1, [0]], ["_radio", "", [""]]];

if (isNull _housing) exitWith { objNull };

private _fitting = getArray (configOf _housing >> QGVAR(slots)) param [_slot - 1, []];
if (_fitting isEqualTo []) exitWith { objNull };

_radio = toLowerANSI _radio;
if !(_radio in _fitting) then { _radio = "" };

private _radios = _housing getVariable [QGVAR(radios), createHashMap];
_radios set [_slot, _radio];
_housing setVariable [QGVAR(radios), _radios];

private _racks = getNumber (configOf _housing >> QGVAR(racks));
private _hasSlot = _racks == 0 || { _slot <= (_housing getVariable [QGVAR(racks), _racks]) };
if (!_hasSlot) then { _radio = "" };

{
    private _shown = _hasSlot && { _x == ([_radio, "empty"] select (_radio == "")) };
    [_housing, format ["mount_%1_%2", _slot, _x], parseNumber !_shown] call FUNC(animatePart);
} forEach (["empty"] + _fitting);

private _models = _housing getVariable [QGVAR(radioModels), createHashMap];
deleteVehicle (_models getOrDefault [_slot, objNull]);
_models deleteAt _slot;

private _model = objNull;
if (_radio != "") then {
    private _cfg = configFile >> QGVAR(radios) >> _radio;
    private _path = getText (configFile >> "CfgWeapons" >> getText (_cfg >> "item") >> "model");
    private _front = getArray (_cfg >> "front");
    private _up = getArray (_cfg >> "up");
    private _panel = getArray (_cfg >> "panel");

    if (getNumber (_cfg >> "useItemModel") == 0 || { !fileExists _path }) then {
        // the placeholders' origin is the middle of their front
        _path = getText (_cfg >> "placeholder");
        _front = [0, 1, 0];
        _up = [0, 0, 1];
        _panel = [0, 0, 0];
    };
    // createSimpleObject wants the path without the leading backslash
    _path = _path trim ["\", 1];

    _model = createSimpleObject [_path, getPosWorld _housing, true];
    _model setVariable [QGVAR(place), [format ["slot_%1_%2", _slot, _radio], _front, _up, _panel]];
    _models set [_slot, _model];
};
_housing setVariable [QGVAR(radioModels), _models];

[_housing] call FUNC(placeRadio);

// the radio models go with the housing, and follow it when it is moved in 3DEN
if !(_housing getVariable [QGVAR(hasEvents), false]) then {
    _housing setVariable [QGVAR(hasEvents), true];
    _housing addEventHandler ["Deleted", {
        params ["_housing"];
        { deleteVehicle _y } forEach (_housing getVariable [QGVAR(radioModels), createHashMap]);
    }];
    if (is3DEN) then {
        _housing addEventHandler ["Dragged3DEN", { _this call FUNC(placeRadio) }];
        _housing addEventHandler ["AttributesChanged3DEN", { _this call FUNC(placeRadio) }];
    };
};

_model
