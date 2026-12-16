#include "..\script_component.hpp"

/*
* Author: Zorn
* Takes the radio out of a relay case on the server and gives it to the unit. Only once: when two players take it out at
* the same moment, the second one gets a message and no radio.
*
* Arguments:
* 0: Unit that gets the radio <OBJECT>
* 1: Relay case <OBJECT>
* 2: Rack ID <STRING>
* 3: Radio ID <STRING>
*
* Return Value:
* Taken out <BOOL>
*
* Example:
* [player, _case, "acre_vrc110_id_1", "acre_prc152_id_1"] call acrex_relay_portable_fnc_takeRadioServer
*
* Public: No
*/

params [["_unit", objNull, [objNull]], ["_case", objNull, [objNull]], ["_rack", "", [""]], ["_radio", "", [""]]];

if (!isServer || { !alive _unit } || { isNull _case }) exitWith { false };

private _index = ([_case] call acre_sys_rack_fnc_getVehicleRacks) findIf { _x == _rack };
if (_index == -1) exitWith { false };

// without an ID ACRE2 is still setting the radio up
private _ready = "_id_" in toLower _radio;
if (!_ready || { ([_rack] call acre_sys_rack_fnc_getMountedRadio) != _radio }) exitWith {
    [ QGVAR(notify), [[LSTRING(radioStarting), LSTRING(radioTaken)] select _ready], _unit ] call CBA_fnc_targetEvent;
    false
};

[_rack, _radio] call FUNC(emptyRack);
[ QGVAR(giveRadio), [_unit, _radio], _unit ] call CBA_fnc_targetEvent;

// the other racks can be reached again at once
[_case] call FUNC(updateCase);

true
