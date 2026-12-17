#include "..\script_component.hpp"

/*
* Author: Zorn
* Keeps a relay in step with the Radio Station Rack it stands in (addon racks): it is on while one of the slots is in Relay Mode,
* and has the rack's station name. Any rack becomes a relay the first time one of its slots is in Relay Mode; one that never is costs
* nothing. Simple or Tuned: variable acrex_relay_mode of the object. Server only, called by the rack's events.
*
* Arguments:
* 0: Object <OBJECT>
*
* Return Value:
* None
*
* Example:
* [_case] call acrex_relay_fnc_followRack
*
* Public: No
*/

params ["_object"];

if (!isServer) exitWith {};

private _slots = _object getVariable [QEGVAR(racks,slots), []];
private _active = false;
{ if (([_object, _forEachIndex] call EFUNC(racks,getMode)) isEqualTo "relay") exitWith { _active = true } } forEach _slots;

private _name = [_object] call EFUNC(racks,getName);
private _relays = call FUNC(getRelays);
private _index = _relays findIf { (_x get "object") isEqualTo _object };
if (_index == -1) exitWith {
    if (!_active || { !alive _object }) exitWith {};
    [_object, [["rackObject", _object], ["name", _name], ["mode", _object getVariable [QGVAR(mode), MODE_SIMPLE]]]] call FUNC(addRelay);
};
if (((_relays select _index) get "name") isNotEqualTo _name) then { [_object, [["name", _name]]] call FUNC(updateRelay) };
[_object, _active] call FUNC(setRelayActive);
