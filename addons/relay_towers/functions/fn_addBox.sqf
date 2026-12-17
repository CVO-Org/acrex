#include "..\script_component.hpp"

/*
* Author: Zorn
* Puts a connector box at the foot of a tower. It stands for the tower's antenna: racks are connected to it (addon racks). Server only.
*
* Arguments:
* 0: Tower, one of the list <OBJECT>
*
* Return Value:
* Box <OBJECT>
*
* Example:
* [_tower] call acrex_relay_towers_fnc_addBox
*
* Public: No
*/

params ["_tower"];

private _config = [_tower] call FUNC(getTowerConfig);
if (!isServer || { isNull _config }) exitWith { objNull };

([_tower] call FUNC(getBoxPlace)) params ["_place", "_dir"];
_place = _place + [0];

private _box = createVehicle [QGVAR(box), _place, [], 0, "CAN_COLLIDE"];
_box allowDamage false;
_box setDir _dir;
_box setPosATL _place;
// the mission maker's number of sockets, else that of the list
private _racks = missionNamespace getVariable [format [QSET(racks_%1), configName _config], getNumber (_config >> "racks")];
_racks = (1 max round _racks) min MAX_RACKS;
private _mounting = getText (_config >> "mounting");
// upright, like the tower and its masts
[_box, _racks, _mounting] call EFUNC(housings,setConnectors);

// on every machine, also for players who join later
private _position = getPosASL _tower;
_box setVariable [QGVAR(tip), _position vectorAdd [0, 0, getNumber (_config >> "antennaHeight")], true];
_box setVariable [QEGVAR(racks,maxRacks), _racks, true];

GVAR(boxes) pushBack [_tower, _box, getObjectType _tower == 1, _position, getModelInfo _tower select 0];

// for racks that connect at mission start
[QEGVAR(racks,antennaAdded), [_box]] call CBA_fnc_localEvent;

_box
