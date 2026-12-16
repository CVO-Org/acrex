#include "..\script_component.hpp"

/*
* Author: Zorn
* Module function of the relay tower module (acrex_relay_towers_module). The server finds the nearest known tower and puts
* a relay cabinet on it. Without one, the mission maker or Zeus gets a message and the RPT a warning.
* Placed by Zeus, the module has no attributes: the defaults below count.
*
* Arguments:
* 0: Module <OBJECT>
* 1: Synchronized units <ARRAY> (not used)
* 2: Activated <BOOL>
*
* Return Value:
* None
*
* Example:
* [_logic, [], true] call acrex_relay_towers_fnc_moduleTower
*
* Public: No
*/

params ["_logic", "", ["_activated", true]];

if (!isServer || { !_activated }) exitWith {};

// read now: the module is deleted after use
private _position = ASLToAGL getPosASL _logic;
private _radius = _logic getVariable ["Radius", 50];
private _settings = [
    [
        _logic getVariable ["Radio_1", "prc117f"],
        _logic getVariable ["Radio_2", "prc117f"],
        _logic getVariable ["Radio_3", ""],
        _logic getVariable ["Radio_4", ""],
        _logic getVariable ["Radio_5", ""]
    ],
    _logic getVariable ["Active", true],
    _logic getVariable ["Preset", ""],
    _logic getVariable ["Colour", "gray"],
    _logic getVariable ["Wear", "light"],
    _logic getVariable ["Racks", 0],
    _logic getVariable ["Mounting", ""]
];

// the relay addon's list of relays is there after its postInit
[{ !isNil QEGVAR(relay,relays) }, {
    params ["_position", "_radius", "_settings"];

    private _tower = [_position, _radius] call FUNC(findTower);
    if (isNull _tower) exitWith {
        WARNING_2("no known tower within %1 m of %2",_radius,_position);
        [QGVAR(report), [LSTRING(noTower), _radius]] call CBA_fnc_globalEvent;
    };

    private _cabinet = ([_tower] + _settings) call FUNC(addCabinet);
    INFO_3("relay cabinet %1 on tower %2 at %3",_cabinet,_tower,_position);
}, [_position, _radius, _settings]] call CBA_fnc_waitUntilAndExecute;
