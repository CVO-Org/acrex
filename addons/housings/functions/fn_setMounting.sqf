#include "..\script_component.hpp"

/*
* Author: Zorn
* Sets what a radio cabinet stands on or hangs from. The box stays where it is, only its own post raises it, with its radios.
* Called on the server, every player sees it, also those who join later (acrex_housings_fnc_share); elsewhere the effect is local.
*
* Arguments:
* 0: Cabinet <OBJECT>
* 1: Mounting <STRING> (default: "") - "ground": own feet, "post": own post, "mast": bracket for a mast that is already
*    there, "none": only the box, "": keeps the current one
*
* Return Value:
* Mounting set, "" if the object is no cabinet <STRING>
*
* Example:
* [cursorObject, "mast"] call acrex_housings_fnc_setMounting
*
* Public: Yes
*/

params [["_housing", objNull, [objNull]], ["_mounting", "", [""]]];

if (isNull _housing) exitWith { "" };

private _racks = getNumber (configOf _housing >> QGVAR(racks));
if (_racks == 0) exitWith { "" };
_racks = _housing getVariable [QGVAR(racks), _racks];

_mounting = toLowerANSI _mounting;
if !(_mounting in ["ground", "post", "mast", "none"]) then { _mounting = _housing getVariable [QGVAR(mounting), "ground"] };
_housing setVariable [QGVAR(mounting), _mounting];

[_housing, "ground", parseNumber (_mounting != "ground")] call FUNC(animatePart);
for "_i" from 1 to 5 do {
    [_housing, format ["bracket_%1", _i], parseNumber !(_mounting in ["post", "mast"] && { _i == _racks })] call FUNC(animatePart);
    [_housing, format ["post_%1", _i], parseNumber !(_mounting == "post" && { _i == _racks })] call FUNC(animatePart);
};
[_housing, "lift", parseNumber (_mounting == "post")] call FUNC(animatePart);
[_housing] call FUNC(placeRadio);
[_housing] call FUNC(share);

_mounting
