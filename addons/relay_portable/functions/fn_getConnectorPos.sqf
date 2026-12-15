#include "..\script_component.hpp"

/*
* Author: Zorn
* Where the cable is plugged into a ground spike: the connector on the side of the ground spike, with a mast on top of it.
* Only for the look of the cable; reach and signal go by the ground spike object itself.
*
* Arguments:
* 0: Ground spike <OBJECT>
*
* Return Value:
* Position in model space, as for attachTo and modelToWorld <ARRAY>
*
* Example:
* [_gsa] call acrex_relay_portable_fnc_getConnectorPos
*
* Public: No
*/

params [["_gsa", objNull, [objNull]]];

private _pos = switch (true) do {
    case (_gsa isKindOf "vhf30108spike"): { CONNECTOR_POS };
    case (_gsa isKindOf "vhf30108Item"): { CONNECTOR_POS vectorAdd [0, 0, MAST_HEIGHT] };
    // another ground spike: the origin of its model, at the ground
    default { [0, 0, 0] };
};

// the game centres the model with mast: boundingCenter is that centre, from the model's own origin (measured in game)
_pos vectorDiff (boundingCenter _gsa)
