#include "..\script_component.hpp"

/*
* Author: Zorn
* Paints a housing in one of its colours (acrex_housings_colours[]) at one of its wear levels (acrex_housings_wears[]).
* An argument left "" keeps the current one; an unknown name falls back to the config's default.
* Called on the server, every player sees it, also those who join later (acrex_housings_fnc_share); elsewhere the effect is local.
*
* Arguments:
* 0: Housing <OBJECT>
* 1: Colour <STRING> (default: "") - "gray", "olive", "black", "sand"
* 2: Wear <STRING> (default: "") - "new", "light", "weathered"
*
* Return Value:
* [colour, wear] set, [] if the object is no housing <ARRAY>
*
* Example:
* [cursorObject, "olive"] call acrex_housings_fnc_setLook
* [cursorObject, "", "weathered"] call acrex_housings_fnc_setLook
*
* Public: Yes
*/

params [["_housing", objNull, [objNull]], ["_colour", "", [""]], ["_wear", "", [""]]];

if (isNull _housing) exitWith { [] };

private _cfg = configOf _housing;
private _painted = getArray (_cfg >> QGVAR(painted));
if (_painted isEqualTo []) exitWith { [] };

getArray (_cfg >> QGVAR(defaultLook)) params ["_defaultColour", "_defaultWear"];
if (_colour == "") then { _colour = _housing getVariable [QGVAR(colour), _defaultColour] };
if (_wear == "") then { _wear = _housing getVariable [QGVAR(wear), _defaultWear] };
_colour = toLowerANSI _colour;
_wear = toLowerANSI _wear;
if !(_colour in getArray (_cfg >> QGVAR(colours))) then { _colour = _defaultColour };
if !(_wear in getArray (_cfg >> QGVAR(wears))) then { _wear = _defaultWear };

private _selections = getArray (_cfg >> "hiddenSelections");
{
    _x params ["_selection", "_texture", "_material"];
    private _index = _selections find _selection;
    _housing setObjectTexture [_index, format [_texture, _colour, _wear]];
    _housing setObjectMaterial [_index, format [_material, _wear]];
} forEach _painted;

_housing setVariable [QGVAR(colour), _colour];
_housing setVariable [QGVAR(wear), _wear];

[_housing] call FUNC(share);

[_colour, _wear]
