#include "..\script_component.hpp"

/*
* Author: Zorn
* Server, every CHECK_INTERVAL: keeps the external antennas, cables and radios of the Radio Station Racks right.
* The connection ends when
* - the antenna is destroyed,
* - the rack or the antenna has been moved out of reach (acrex_racks_fnc_getReach),
* - a player has disconnected it with ACRE2's action at the ground spike,
* - the antenna is gone and doesn't come back: picked up or deleted.
* When a player puts a mast on a ground spike or takes it off, ACRE2 deletes it and makes a new one of the other kind. For
* MAST_CHANGE_TIME the rack waits for it: one that wasn't there before and is free. It goes on with that
* (acrex_racks_fnc_followMast).
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] call acrex_racks_fnc_checkConnections
*
* Public: No
*/

{
    private _object = _x;
    // a new ground spike is being put in its place, at most 1 s (acrex_racks_fnc_followMast)
    if (_object getVariable [QGVAR(mastChange), false]) then { continue };

    private _place = _object getVariable [QGVAR(antennaPlace), []];
    if (_place isEqualTo []) then { [_object] call FUNC(updateAntennas); continue };

    _place params ["_class", "_pos", "", "_ended", "_others"];
    private _antenna = _object getVariable [QGVAR(externalAntenna), objNull];

    if (isNull _antenna) then {
        [_object] call FUNC(removeCable);
        if (_ended < 0) then { _ended = CBA_missionTime; _place set [3, _ended] };
        private _new = (([[_class, _pos]] call FUNC(getMastPairs)) - _others) select { [_x] call FUNC(isAntennaFree) };
        if (_new isNotEqualTo []) then { [_object, _new select 0] call FUNC(followMast); continue };
        if (CBA_missionTime - _ended > MAST_CHANGE_TIME) then {
            INFO_1("%1: external antenna gone, disconnected",_object);
            [_object] call FUNC(disconnectServer);
        };
        continue
    };

    private _reason = call {
        if (!alive _antenna) exitWith { "destroyed" };
        // by ACRE2 and still there after a second: no mast change
        if (_ended >= 0 && { CBA_missionTime - _ended > 1 }) exitWith { "disconnected at the ground spike" };
        if (_object distance _antenna > ([_object] call FUNC(getReach))) exitWith { format ["%1 m away", _object distance _antenna] };
        ""
    };
    if (_reason isNotEqualTo "") then {
        INFO_3("%1 disconnected from antenna %2: %3",_object,_antenna,_reason);
        [_object] call FUNC(disconnectServer);
        continue
    };
    if (_ended >= 0) then { continue };

    _place set [1, getPosASL _antenna];
    _place set [2, vectorDir _antenna];
    _place set [4, [_antenna] call FUNC(getMastPairs)];
    [_object] call FUNC(updateAntennas);

    // moved: a cable doesn't move any more once its end is attached (acrex_racks_fnc_createCable). Not while the rack is carried or
    // dragged (ACE attaches it to the player), only once it has been put down
    (_object getVariable [QGVAR(cableEnds), [[0, 0, 0], [0, 0, 0]]]) params ["_objectPos", "_antennaPos"];
    if (isNull attachedTo _object && { getPosASL _object vectorDistance _objectPos > CABLE_MOVED || { getPosASL _antenna vectorDistance _antennaPos > CABLE_MOVED } }) then {
        [_object, _antenna] call FUNC(createCable);
    };
} forEach (GVAR(racks) select { !isNull _x });
