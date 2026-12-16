#include "..\script_component.hpp"

/*
* Author: Zorn
* Checks relay settings given by a script: returns a copy with the known settings of the right type and writes a
* warning to the RPT for everything else. Server only.
*
* Arguments:
* 0: Settings <HASHMAP or ARRAY of [key, value]> - keys as in acrex_relay_fnc_addRelay
*
* Return Value:
* Valid settings <HASHMAP>
*
* Example:
* [[["height", 12], ["hight", 12]]] call acrex_relay_fnc_checkSettings
*
* Public: No
*/

params [ ["_settings", createHashMap, [createHashMap, []]] ];

if (_settings isEqualType []) then {
    private _pairs = _settings select { _x isEqualType [] && { count _x == 2 } && { (_x select 0) isEqualType "" } };
    if (count _pairs != count _settings) then { WARNING_1("relay settings must be [key - value] pairs: %1",_settings); };
    _settings = createHashMapFromArray _pairs;
};

private _types = createHashMapFromArray [
    ["name",          ""],
    ["antenna",       ""],
    ["height",        0],
    ["power",         0],
    ["mode",          ""],
    ["radio",         ""],
    ["rackObject",    objNull],
    ["powerFactor",   0],
    ["active",        true],
    ["groundSpike",   true],
    ["ownRackObject", objNull]      // internal
];

private _valid = createHashMap;
{
    private _type = _types get _x;
    if (isNil "_type") then {
        WARNING_1("unknown relay setting: %1",_x);
        continue
    };
    if (isNil "_y" || { !(_y isEqualType _type) }) then {
        private _value = [_y] param [0, "nil"];
        WARNING_3("relay setting %1: wrong type of value %2 - expected %3",_x,_value,typeName _type);
        continue
    };
    if (_x isEqualTo "antenna" && { !isClass (configFile >> "CfgAcreComponents" >> _y) }) then {
        WARNING_1("relay setting antenna: ACRE2 has no antenna class %1",_y);
        continue
    };
    if (_x isEqualTo "mode" && { !(_y in [MODE_SIMPLE, MODE_TUNED]) }) then {
        WARNING_1("relay setting mode must be simple or tuned: %1",_y);
        continue
    };
    _valid set [_x, _y];
} forEach _settings;

_valid
