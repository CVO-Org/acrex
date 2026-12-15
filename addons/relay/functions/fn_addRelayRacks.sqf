#include "..\script_component.hpp"

/*
* Author: Zorn
* Adds ACRE2 racks with radios to a relay (usable on foot within 10 m, "external") - on its rack object, if its
* config names one (acrex_relay_fnc_createRackObject) - and stores that object in the relay ("rackObject").
* The clients find the rack radios from there (acrex_relay_fnc_getRelayRadios): ACRE2 only knows radio IDs on
* machines with a player, not on a dedicated server. Server only.
* The racks themselves: acrex_relay_fnc_addRacks.
*
* Arguments:
* 0: Object <OBJECT>
* 1: Racks: [[rack class, radio class, starting channel (default: 1)], ...] <ARRAY>
*
* Return Value:
* None
*
* Example:
* [_object, [["ACRE_VRC103", "ACRE_PRC117F", 1]]] call acrex_relay_fnc_addRelayRacks
*
* Public: No
*/

params ["_object", "_racks"];

if !(isServer) exitWith {};

// the racks go on a low object at the foot of the relay (acrex_relay_rackObject), see acrex_relay_fnc_createRackObject
private _rackObject = [_object] call FUNC(createRackObject);
[_object, [
    ["rackObject", _rackObject],
    ["ownRackObject", [_rackObject, objNull] select (_rackObject isEqualTo _object)]
]] call FUNC(updateRelay);

// set by a player's machine once the radios are there (acrex_relay_fnc_setRackChannels)
_rackObject setVariable [QGVAR(channels), _racks apply { [_x select 0, _x select 1, _x param [2, 1]] }, true];

private _rackList = _racks apply {
    _x params ["_rackClass", "_radioClass"];
    [_rackClass, _radioClass, ""]
};
{ _x set [2, format ["%1 %2", localize LSTRING(rackName), _forEachIndex + 1]]; } forEach _rackList;

[_rackObject, _rackList, localize LSTRING(rackShortName), false, _object getVariable [QGVAR(preset), ""]] call FUNC(addRacks);
