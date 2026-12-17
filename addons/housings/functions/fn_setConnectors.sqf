#include "..\script_component.hpp"

/*
* Author: Zorn
* Sets how many sockets a connector box has and what it hangs on. Places without a socket have a cover. Called on the server, every
* player sees it, also those who join later.
*
* Arguments:
* 0: Connector box <OBJECT>
* 1: Sockets, 1 to 6 <NUMBER>
* 2: Mounting <STRING> (default: "post") - "post": its own post, "mast": clamps for a mast that is already there, "wall": a plate for a wall,
*    "none": only the box
*
* Return Value:
* Sockets set, 0 if the object is no connector box <NUMBER>
*
* Example:
* [_box, 2, "mast"] call acrex_housings_fnc_setConnectors
*
* Public: Yes
*/

params [["_box", objNull, [objNull]], ["_sockets", 6, [0]], ["_mounting", "post", [""]]];

private _places = getNumber (configOf _box >> QGVAR(connectors));
if (isNull _box || { _places == 0 }) exitWith { 0 };

_sockets = 1 max (round _sockets) min _places;
for "_i" from 1 to _places do {
    [_box, format ["socket_%1", _i], parseNumber (_i > _sockets)] call FUNC(animatePart);
    [_box, format ["cover_%1", _i], parseNumber (_i <= _sockets)] call FUNC(animatePart);
};
{
    _x params ["_part", "_name"];
    [_box, _part, parseNumber (_mounting isNotEqualTo _name)] call FUNC(animatePart);
} forEach [["post", "post"], ["clamps", "mast"], ["wall", "wall"]];

_sockets
