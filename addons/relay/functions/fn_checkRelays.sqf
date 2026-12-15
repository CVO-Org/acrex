#include "..\script_component.hpp"

/*
* Author: Zorn
* Server loop over all relays (every RELAY_CHECK_INTERVAL s):
*   object deleted   - drops the relay, deletes its rack object, event acrex_relay_removed
*   object destroyed - deletes its rack object (nobody keeps using the radios of a dead relay), event
*                      acrex_relay_destroyed
*   object moved     - puts the rack object back on the ground at its foot (Zeus, scripts)
* A loop instead of event handlers: "Killed" only fires where the object is local, and an object placed by Zeus is
* local to the Zeus client.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call acrex_relay_fnc_checkRelays
*
* Public: No
*/

private _relays = missionNamespace getVariable [QGVAR(relays), []];

private _deleted = _relays select { isNull (_x get "object") };
if (_deleted isNotEqualTo []) then {
    _relays = _relays select { !isNull (_x get "object") };
    missionNamespace setVariable [ QGVAR(relays), _relays, true ];
    {
        deleteVehicle (_x get "ownRackObject");
        [ QGVAR(removed), [objNull, _x get "id"] ] call CBA_fnc_globalEvent;
    } forEach _deleted;
};

{
    private _object = _x get "object";
    private _rackObject = _x get "ownRackObject";

    if (!alive _object) then {
        // once per relay; the variable lives on the server only
        if (_object getVariable [QGVAR(destroyedRaised), false]) then { continue };
        _object setVariable [QGVAR(destroyedRaised), true];
        deleteVehicle _rackObject;
        [ QGVAR(destroyed), [_object, _x get "id"] ] call CBA_fnc_globalEvent;
        continue
    };

    if (isNull _rackObject) then { continue };
    (_rackObject getVariable [QGVAR(placedFor), [getPosASL _object, getDir _object]]) params ["_pos", "_dir"];
    if (_pos distance getPosASL _object > 0.1 || { abs (_dir - getDir _object) > 1 }) then {
        [_object, _rackObject] call FUNC(placeRackObject);
    };
} forEach _relays;
