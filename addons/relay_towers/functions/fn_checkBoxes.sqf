#include "..\script_component.hpp"

/*
* Author: Zorn
* Server loop over the connector boxes (every TOWER_CHECK_INTERVAL s): when a tower was destroyed, or a placed one was deleted, its racks
* are disconnected and the box goes. A terrain tower that became objNull was only unloaded by the game: it is looked up again at its place.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] call acrex_relay_towers_fnc_checkBoxes
*
* Public: No
*/

if (GVAR(boxes) isEqualTo []) exitWith {};

GVAR(boxes) = GVAR(boxes) select {
    _x params ["_tower", "_box", "_isTerrain", "_position", "_model"];

    if (isNull _tower && { _isTerrain } && { !isNull _box }) then {
        private _found = (nearestTerrainObjects [ASLToAGL _position, [], TOWER_SAME_PLACE, false, true]) select {
            (getModelInfo _x select 0) == _model
        };
        if (_found isNotEqualTo []) then {
            _tower = _found select 0;
            _x set [0, _tower];
        };
    };

    private _stands = if (isNull _tower) then { _isTerrain } else { alive _tower };
    if (!_stands && { !isNull _box }) then {
        { [_x] call EFUNC(racks,disconnectServer) } forEach +((_box getVariable [QEGVAR(racks,connectedRacks), []]) select { !isNull _x });
        deleteVehicle _box;
    };
    _stands && { !isNull _box }
};
