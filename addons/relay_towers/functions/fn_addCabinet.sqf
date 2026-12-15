#include "..\script_component.hpp"

/*
* Author: Zorn
* Puts a radio cabinet on a known tower and makes it a relay. Server only.
* The cabinet is the relay, not the tower: variables on terrain buildings can get lost when the game streams them, and
* ACRE2 measures the rack access to the object's centre, which on a tall tower is out of reach (#5, #32).
*
* Arguments:
* 0: Tower (acrex_relay_towers_fnc_findTower) <OBJECT>
* 1: Radios from the lowest shelf up: "prc117f", "prc152", "prc148", "" for an empty one <ARRAY> (default: ["prc117f"])
*    A cabinet with fewer shelves takes the first ones that are not empty
* 2: Relay on at start <BOOL> (default: true)
* 3: ACRE2 preset of the radios, "" for none <STRING> (default: "")
* 4: Colour <STRING> (default: "gray")
* 5: Wear <STRING> (default: "light")
* 6: Racks, 1 to 5, 0 as in the tower list <NUMBER> (default: 0)
* 7: Mounting: "ground", "post", "mast", "none", "" as in the tower list <STRING> (default: "")
*
* Return Value:
* Cabinet, objNull if the tower has no measured place for it <OBJECT>
*
* Example:
* [_tower, ["prc117f", "prc152", ""]] call acrex_relay_towers_fnc_addCabinet
*
* Public: Yes
*/

params [
    ["_tower", objNull, [objNull]],
    ["_radios", ["prc117f"], [[]]],
    ["_active", true, [true]],
    ["_preset", "", [""]],
    ["_colour", "gray", [""]],
    ["_wear", "light", [""]],
    ["_racks", 0, [0]],
    ["_mounting", "", [""]]
];

if (!isServer || { isNull _tower }) exitWith { objNull };

private _config = [_tower] call FUNC(getTowerConfig);
private _offset = getArray (_config >> "cabinetPosition");
if (_offset isEqualTo []) exitWith { objNull };

private _position = _tower modelToWorldWorld _offset;
private _dir = getNumber (_config >> "cabinetDir");
if !(_racks in [1, 2, 3, 4, 5]) then { _racks = getNumber (_config >> "racks") };
if !(_mounting in ["ground", "post", "mast", "none"]) then { _mounting = getText (_config >> "mounting") };

private _cabinet = createVehicle [QGVAR(cabinet), [0, 0, 0], [], 0, "CAN_COLLIDE"];
_cabinet allowDamage false;
_cabinet setPosASL _position;
_cabinet setVectorDirAndUp [_tower vectorModelToWorld [sin _dir, cos _dir, 0], [0, 0, 1]];

GVAR(placed) pushBack [
    _tower,
    _cabinet,
    getObjectType _tower == 1,
    getPosASL _tower,
    getModelInfo _tower select 0
];

if (count _radios > _racks) then {
    _radios = (_radios select { _x != "" }) select [0, _racks];
};

private _jipId = [QGVAR(dress), [_cabinet, _colour, _wear, _radios, _racks, _mounting]] call CBA_fnc_globalEventJIP;
[_jipId, _cabinet] call CBA_fnc_removeGlobalEventJIP;   // only once the cabinet is gone

// the relay's height counts from its object, here the cabinet up on the platform
private _antennaHeight = getNumber (_config >> "antennaHeight") - ((_position select 2) - (getPosASL _tower select 2));

_cabinet setVariable [QEGVAR(relay,preset), _preset];
[_cabinet, [
    ["antenna",     getText   (_config >> "antenna")],
    ["height",      _antennaHeight],
    ["power",       getNumber (_config >> "power")],
    ["powerFactor", getNumber (_config >> "powerFactor")],
    ["active",      _active]
]] call EFUNC(relay,addRelay);

// ACRE2 rack and radio class for each radio
private _rackTypes = createHashMapFromArray [
    ["prc117f", ["ACRE_VRC103", "ACRE_PRC117F"]],
    ["prc152",  ["ACRE_VRC110", "ACRE_PRC152"]],
    ["prc148",  ["ACRE_VRC111", "ACRE_PRC148"]]
];
private _acreRacks = (_radios select { _x in _rackTypes }) apply { _rackTypes get _x };
if (_acreRacks isNotEqualTo []) then {
    [_cabinet, _acreRacks] call EFUNC(relay,addRelayRacks);
};

_cabinet
