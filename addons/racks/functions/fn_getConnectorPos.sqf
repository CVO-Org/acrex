#include "..\script_component.hpp"

/*
* Author: Zorn
* Where the cable of a rack is plugged into an external antenna (config acrex_racks_antennas): one point for all (cablePoint), or a
* socket for each rack (cablePoints, memory points of the model). A rack gets the first free socket when it is connected and keeps it
* (acrex_racks_fnc_linkAntenna).
*
* Arguments:
* 0: External antenna <OBJECT>
* 1: Rack <OBJECT> (default: objNull)
*
* Return Value:
* Position in the model, as for attachTo <ARRAY>
*
* Example:
* [_gsa] call acrex_racks_fnc_getConnectorPos
*
* Public: No
*/

params [["_gsa", objNull, [objNull]], ["_object", objNull, [objNull]]];

private _config = configFile >> QGVAR(antennas) >> typeOf _gsa;
private _sockets = getArray (_config >> "cablePoints");
if (_sockets isNotEqualTo []) exitWith {
    _gsa selectionPosition [_sockets select ((_object getVariable [QGVAR(socket), 0]) min (count _sockets - 1)), "Memory"]
};

private _pos = getArray (_config >> "cablePoint");
// not in the list: the origin of its model, at the ground
if (count _pos != 3) then { _pos = [0, 0, 0] };

// the game centres the model with mast: boundingCenter is that centre, from the model's own origin (measured in game)
_pos vectorDiff (boundingCenter _gsa)
