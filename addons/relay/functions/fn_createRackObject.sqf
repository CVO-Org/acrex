#include "..\script_component.hpp"

/*
* Author: Zorn
* Creates the low object at the foot of a relay that carries its radio racks. ACRE2 measures the rack access
* (10 m) to the model centre, which on a tall tower is out of reach from the ground (#5).
* The object is attached to the relay and can't be damaged. acrex_relay_fnc_checkRelays puts it back on the ground when
* the relay was moved and deletes it when the relay is deleted or destroyed, acrex_relay_fnc_removeRelay when it is
* no longer a relay - so it has to be stored in the relay as "ownRackObject".
* Server only.
*
* Config entries of the relay class:
*   acrex_relay_rackObject     - class of the object, empty = racks on the relay itself <STRING>
*   acrex_relay_rackOffset[]   - {x, y} from the relay's position in its model directions, in metres <ARRAY>
*
* Arguments:
* 0: Relay object <OBJECT>
*
* Return Value:
* Object for the racks (the relay itself without acrex_relay_rackObject) <OBJECT>
*
* Example:
* [_tower] call acrex_relay_fnc_createRackObject
*
* Public: No
*/

params ["_relay"];

private _config = configOf _relay;
private _class = getText (_config >> QGVAR(rackObject));
if (_class isEqualTo "" || { !isClass (configFile >> "CfgVehicles" >> _class) }) exitWith {
    if (_class isNotEqualTo "") then { WARNING_1("relay rack object class %1 not found - racks go on the relay",_class); };
    _relay
};

private _rackObject = createVehicle [_class, ASLToATL getPosASL _relay, [], 0, "CAN_COLLIDE"];
_rackObject allowDamage false;
[_relay, _rackObject] call FUNC(placeRackObject);

// for the ACE actions of acrex_relay_terminal
_rackObject setVariable [QGVAR(relayObject), _relay, true];
_relay setVariable [QGVAR(rackObject), _rackObject, true];

_rackObject
