#include "..\script_component.hpp"

/*
* Author: Zorn
* Server loop over the towers with a cabinet (every TOWER_CHECK_INTERVAL s): when the tower was destroyed, or a placed one
* was deleted, its cabinet is deleted too. acrex_relay_fnc_checkRelays then drops the relay.
* A terrain tower that became objNull was only unloaded by the game: it is looked up again at its place.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call acrex_relay_towers_fnc_checkTowers
*
* Public: No
*/

if (GVAR(placed) isEqualTo []) exitWith {};

GVAR(placed) = GVAR(placed) select {
    _x params ["_tower", "_cabinet", "_isTerrain", "_position", "_model"];

    if (isNull _tower && { _isTerrain } && { !isNull _cabinet }) then {
        private _found = (nearestTerrainObjects [ASLToAGL _position, [], TOWER_SAME_PLACE, false, true]) select {
            (getModelInfo _x select 0) == _model
        };
        if (_found isNotEqualTo []) then {
            _tower = _found select 0;
            _x set [0, _tower];
        };
    };

    private _stands = if (isNull _tower) then { _isTerrain } else { alive _tower };
    if (!_stands) then { deleteVehicle _cabinet };
    _stands && { !isNull _cabinet }
};
