#include "..\script_component.hpp"

/*
* Author: Zorn
* Returns the position, direction and antenna class of a relay's antenna. In a Radio Station Rack each radio has its own one
* (acrex_racks_fnc_getRelayRadios); other relays have one for all.
* Determined from the relay object, not by ACRE2's antenna search: that one writes script errors for rack radios.
* A "groundSpike" relay uses the ground spike connected to its radio, the way ACRE2 places a ground spike antenna
* (sys_components fnc_findAntenna: the object's position, raised by the antenna's height along the object's up vector).
* Without a connected ground spike it falls back to the relay object (isRelayUsable keeps such a relay out anyway).
*
* Arguments:
* 0: Relay <HASHMAP>
* 1: Its radio that forwards <STRING> (default: "", the first one)
*
* Return Value:
* [position ASL <ARRAY>, direction <ARRAY>, antenna class <STRING>] <ARRAY>
*
* Example:
* [_relay] call acrex_relay_fnc_getRelayAntenna
*
* Public: No
*/

params ["_relay", ["_radio", ""]];

private _object = _relay get "object";

private _rackObject = _relay getOrDefault ["rackObject", objNull];
private _rackRadios = if ([_rackObject] call EFUNC(racks,isRack)) then { [_rackObject] call FUNC(getRackRadios) } else { [] };
if (_rackRadios isNotEqualTo []) exitWith {
    private _index = _rackRadios findIf { (_x select 0) isEqualTo _radio };
    (_rackRadios select (_index max 0)) params ["", "_antenna", "_tip", "_dir"];
    [_tip, _dir, _antenna]
};

private _gsa = if (_relay getOrDefault ["groundSpike", false]) then { [_relay] call FUNC(getRelayGroundSpike) } else { objNull };
if (!isNull _gsa) exitWith {
    private _antenna = getText (configOf _gsa >> "AcreComponents" >> "componentName");
    private _height = getNumber (configFile >> "CfgAcreComponents" >> _antenna >> "height");
    [
        (getPosASL _gsa) vectorAdd (vectorUp _gsa vectorMultiply _height),
        vectorDir _gsa,
        _antenna
    ]
};

[
    (getPosASL _object) vectorAdd [0, 0, _relay get "height"],
    vectorDir _object,
    _relay get "antenna"
]
