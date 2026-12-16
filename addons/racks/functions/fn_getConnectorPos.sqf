#include "..\script_component.hpp"

/*
* Author: Zorn
* Where the cable is plugged into an external antenna (config acrex_racks_antennas, cablePoint).
* Only for the look of the cable; reach and signal go by the ground spike object itself.
*
* Arguments:
* 0: Ground spike <OBJECT>
*
* Return Value:
* Position in model space, as for attachTo and modelToWorld <ARRAY>
*
* Example:
* [_gsa] call acrex_racks_fnc_getConnectorPos
*
* Public: No
*/

params [["_gsa", objNull, [objNull]]];

private _pos = getArray (configFile >> QGVAR(antennas) >> typeOf _gsa >> "cablePoint");
// not in the list: the origin of its model, at the ground
if (count _pos != 3) then { _pos = [0, 0, 0] };

// the game centres the model with mast: boundingCenter is that centre, from the model's own origin (measured in game)
_pos vectorDiff (boundingCenter _gsa)
