#include "..\script_component.hpp"

/*
* Author: Zorn
* Sets the station name of a Radio Station Rack. Runs on the server; called elsewhere, it is sent there. A player's request:
* acrex_racks_fnc_renameServer.
* Without a name it is called R1, R2, ... as numbered by the server when it was set up. No number is used twice in a mission, also
* not one that somebody has given by hand. The name is cut to 20 characters and can't hold <, > and &, it stands in structured text.
* CBA event on every machine: "acrex_racks_nameChanged" - [object, name].
*
* Arguments:
* 0: Object <OBJECT>
* 1: Name, "" for its number <STRING>
*
* Return Value:
* None
*
* Example:
* [_box, "Tower North"] call acrex_racks_fnc_setName
*
* Public: Yes
*/

params [["_object", objNull, [objNull]], ["_name", "", [""]]];

if !(isServer) exitWith { [QGVAR(setName), [_object, _name]] call CBA_fnc_serverEvent };
if !([_object] call FUNC(isRack)) exitWith {};

// as characters, not bytes
private _characters = toArray trim ((_name splitString ("<>&" + toString [9, 10, 13])) joinString "");
_name = trim toString (_characters select [0, MAX_NAME]);

if (_name isEqualTo "") then {
    // only known to the server: its number, kept when it gets a name
    _name = _object getVariable [QGVAR(number), ""];
    if (_name isEqualTo "") then {
        private _taken = (GVAR(racks) - [_object]) apply { toUpper ([_x] call FUNC(getName)) };
        _name = format ["R%1", GVAR(nextNumber)];
        while { _name in _taken } do {
            GVAR(nextNumber) = GVAR(nextNumber) + 1;
            _name = format ["R%1", GVAR(nextNumber)];
        };
        GVAR(nextNumber) = GVAR(nextNumber) + 1;
        _object setVariable [QGVAR(number), _name];
    };
};

if (_name isEqualTo ([_object] call FUNC(getName))) exitWith {};
_object setVariable [QGVAR(name), _name, true];
[QGVAR(nameChanged), [_object, _name]] call CBA_fnc_globalEvent;
